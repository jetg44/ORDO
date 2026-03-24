import Foundation
import NaturalLanguage

struct DateExtractionResult {
    let date: Date
    let snippet: String
    let confidence: Double
}

final class NLPDateExtractor {
    static let shared = NLPDateExtractor()
    private init() {}

    private let deadlineKeywords: [String: [String]] = [
        "en": ["deadline", "due", "due by", "due date", "submit", "submission", "exam", "test", "quiz", "midterm", "final"],
        "it": ["consegna", "scadenza", "entro il", "entro", "esame", "compito", "data di consegna"],
        "de": ["abgabe", "frist", "abgabefrist", "bis zum", "einreichung", "prüfung", "klausur", "termin"]
    ]

    func extractDates(from text: String) -> [DateExtractionResult] {
        var results: [DateExtractionResult] = []

        let detectedLanguage = detectLanguage(text)

        let sentences = splitIntoSentences(text)

        for sentence in sentences {
            let trimmed = sentence.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }

            let dates = extractDatesFromSentence(trimmed)
            let hasKeyword = containsDeadlineKeyword(trimmed, language: detectedLanguage)

            for date in dates {
                let confidence = hasKeyword ? min(0.95, 0.7 + Double.random(in: 0...0.25)) : 0.5
                results.append(DateExtractionResult(
                    date: date,
                    snippet: String(trimmed.prefix(200)),
                    confidence: confidence
                ))
            }
        }

        return results.sorted { $0.confidence > $1.confidence }
    }

    private func detectLanguage(_ text: String) -> String {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        guard let language = recognizer.dominantLanguage else { return "en" }
        switch language {
        case .italian: return "it"
        case .german: return "de"
        default: return "en"
        }
    }

    private func splitIntoSentences(_ text: String) -> [String] {
        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = text
        var sentences: [String] = []
        tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { range, _ in
            sentences.append(String(text[range]))
            return true
        }
        if sentences.isEmpty {
            sentences = text.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        }
        return sentences
    }

    private func containsDeadlineKeyword(_ text: String, language: String) -> Bool {
        let lowered = text.lowercased()
        for (_, keywords) in deadlineKeywords {
            for keyword in keywords {
                if lowered.contains(keyword) {
                    return true
                }
            }
        }
        return false
    }

    private func extractDatesFromSentence(_ sentence: String) -> [Date] {
        var dates: [Date] = []

        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue)
        let range = NSRange(sentence.startIndex..., in: sentence)
        let matches = detector?.matches(in: sentence, options: [], range: range) ?? []

        for match in matches {
            if let date = match.date {
                if date > Calendar.current.date(byAdding: .year, value: -1, to: Date())! &&
                   date < Calendar.current.date(byAdding: .year, value: 2, to: Date())! {
                    dates.append(date)
                }
            }
        }

        let additionalDates = parseCustomDatePatterns(sentence)
        dates.append(contentsOf: additionalDates)

        return Array(Set(dates.map { Calendar.current.startOfDay(for: $0) }))
    }

    private func parseCustomDatePatterns(_ text: String) -> [Date] {
        var dates: [Date] = []
        let lowered = text.lowercased()

        let patterns: [(String, String)] = [
            (#"(\d{1,2})[./](\d{1,2})[./](\d{2,4})"#, "dmy"),
            (#"(\d{1,2})\s+(january|february|march|april|may|june|july|august|september|october|november|december)\s+(\d{2,4})"#, "dMy_en"),
            (#"(\d{1,2})\s+(gennaio|febbraio|marzo|aprile|maggio|giugno|luglio|agosto|settembre|ottobre|novembre|dicembre)\s+(\d{2,4})"#, "dMy_it"),
            (#"(\d{1,2})\.\s*(januar|februar|märz|april|mai|juni|juli|august|september|oktober|november|dezember)\s+(\d{2,4})"#, "dMy_de"),
        ]

        let monthsEN = ["january": 1, "february": 2, "march": 3, "april": 4, "may": 5, "june": 6,
                        "july": 7, "august": 8, "september": 9, "october": 10, "november": 11, "december": 12]
        let monthsIT = ["gennaio": 1, "febbraio": 2, "marzo": 3, "aprile": 4, "maggio": 5, "giugno": 6,
                        "luglio": 7, "agosto": 8, "settembre": 9, "ottobre": 10, "novembre": 11, "dicembre": 12]
        let monthsDE = ["januar": 1, "februar": 2, "märz": 3, "april": 4, "mai": 5, "juni": 6,
                        "juli": 7, "august": 8, "september": 9, "oktober": 10, "november": 11, "dezember": 12]

        for (pattern, format) in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { continue }
            let range = NSRange(lowered.startIndex..., in: lowered)
            let matches = regex.matches(in: lowered, options: [], range: range)

            for match in matches {
                var components = DateComponents()

                if format == "dmy" {
                    guard match.numberOfRanges >= 4 else { continue }
                    let dayStr = (lowered as NSString).substring(with: match.range(at: 1))
                    let monthStr = (lowered as NSString).substring(with: match.range(at: 2))
                    let yearStr = (lowered as NSString).substring(with: match.range(at: 3))

                    guard let day = Int(dayStr), let month = Int(monthStr), var year = Int(yearStr) else { continue }
                    if year < 100 { year += 2000 }
                    components = DateComponents(year: year, month: month, day: day)
                } else if format.hasPrefix("dMy") {
                    guard match.numberOfRanges >= 4 else { continue }
                    let dayStr = (lowered as NSString).substring(with: match.range(at: 1))
                    let monthName = (lowered as NSString).substring(with: match.range(at: 2))
                    let yearStr = (lowered as NSString).substring(with: match.range(at: 3))

                    guard let day = Int(dayStr), var year = Int(yearStr) else { continue }
                    if year < 100 { year += 2000 }

                    var month: Int?
                    if format.hasSuffix("_en") { month = monthsEN[monthName] }
                    else if format.hasSuffix("_it") { month = monthsIT[monthName] }
                    else if format.hasSuffix("_de") { month = monthsDE[monthName] }

                    guard let m = month else { continue }
                    components = DateComponents(year: year, month: m, day: day)
                }

                if let date = Calendar.current.date(from: components) {
                    dates.append(date)
                }
            }
        }

        return dates
    }
}
