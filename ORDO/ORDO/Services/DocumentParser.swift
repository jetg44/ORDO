import Foundation
import PDFKit
import Vision
import UIKit

final class DocumentParser {
    static let shared = DocumentParser()
    private init() {}

    func extractText(from data: Data, fileType: FileType) async throws -> String {
        switch fileType {
        case .pdf:
            return extractTextFromPDF(data: data)
        case .docx:
            return extractTextFromDOCX(data: data)
        case .image:
            return try await extractTextFromImage(data: data)
        case .other:
            return String(data: data, encoding: .utf8) ?? ""
        }
    }

    private func extractTextFromPDF(data: Data) -> String {
        guard let document = PDFDocument(data: data) else { return "" }
        var fullText = ""
        for i in 0..<document.pageCount {
            if let page = document.page(at: i), let pageText = page.string {
                fullText += pageText + "\n"
            }
        }
        return fullText
    }

    private func extractTextFromDOCX(data: Data) -> String {
        let tempDir = FileManager.default.temporaryDirectory
        let zipURL = tempDir.appendingPathComponent(UUID().uuidString + ".zip")
        let extractDir = tempDir.appendingPathComponent(UUID().uuidString)

        do {
            try data.write(to: zipURL)
            try FileManager.default.createDirectory(at: extractDir, withIntermediateDirectories: true)

            let process = try unzipDOCX(zipURL: zipURL, to: extractDir)
            guard process else {
                return extractPlainTextFallback(from: data)
            }

            let documentXML = extractDir.appendingPathComponent("word/document.xml")
            let xmlData = try Data(contentsOf: documentXML)
            let text = parseDocumentXML(xmlData)

            try? FileManager.default.removeItem(at: zipURL)
            try? FileManager.default.removeItem(at: extractDir)

            return text
        } catch {
            try? FileManager.default.removeItem(at: zipURL)
            try? FileManager.default.removeItem(at: extractDir)
            return extractPlainTextFallback(from: data)
        }
    }

    private func unzipDOCX(zipURL: URL, to directory: URL) -> Bool {
        guard let archive = try? Data(contentsOf: zipURL) else { return false }

        var offset = 0
        let bytes = [UInt8](archive)

        while offset + 30 < bytes.count {
            guard bytes[offset] == 0x50, bytes[offset+1] == 0x4B,
                  bytes[offset+2] == 0x03, bytes[offset+3] == 0x04 else { break }

            let compressedSize = Int(bytes[offset+18]) | (Int(bytes[offset+19]) << 8) |
                                (Int(bytes[offset+20]) << 16) | (Int(bytes[offset+21]) << 24)
            let uncompressedSize = Int(bytes[offset+22]) | (Int(bytes[offset+23]) << 8) |
                                  (Int(bytes[offset+24]) << 16) | (Int(bytes[offset+25]) << 24)
            let nameLength = Int(bytes[offset+26]) | (Int(bytes[offset+27]) << 8)
            let extraLength = Int(bytes[offset+28]) | (Int(bytes[offset+29]) << 8)
            let compressionMethod = Int(bytes[offset+8]) | (Int(bytes[offset+9]) << 8)

            let nameStart = offset + 30
            guard nameStart + nameLength <= bytes.count else { break }
            let nameData = Data(bytes[nameStart..<nameStart+nameLength])
            guard let fileName = String(data: nameData, encoding: .utf8) else { break }

            let dataStart = nameStart + nameLength + extraLength

            if compressionMethod == 0 && uncompressedSize > 0 {
                guard dataStart + uncompressedSize <= bytes.count else { break }
                let fileData = Data(bytes[dataStart..<dataStart+uncompressedSize])
                let fileURL = directory.appendingPathComponent(fileName)
                try? FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(),
                                                         withIntermediateDirectories: true)
                try? fileData.write(to: fileURL)
            }

            let skip = max(compressedSize, uncompressedSize)
            offset = dataStart + max(skip, 0)
            if offset <= nameStart { break }
        }

        return FileManager.default.fileExists(atPath: directory.appendingPathComponent("word/document.xml").path)
    }

    private func parseDocumentXML(_ data: Data) -> String {
        guard let xmlString = String(data: data, encoding: .utf8) else { return "" }

        var result = ""
        var inTag = false
        var currentTag = ""
        var collectingTag = false

        for char in xmlString {
            if char == "<" {
                inTag = true
                collectingTag = true
                currentTag = ""
                continue
            }
            if char == ">" {
                inTag = false
                collectingTag = false
                if currentTag.hasPrefix("w:p ") || currentTag == "w:p" ||
                   currentTag.hasPrefix("/w:p") {
                    if !result.isEmpty && !result.hasSuffix("\n") {
                        result += "\n"
                    }
                }
                continue
            }
            if inTag {
                if collectingTag {
                    currentTag.append(char)
                }
            } else {
                result.append(char)
            }
        }
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func extractPlainTextFallback(from data: Data) -> String {
        return String(data: data, encoding: .utf8) ?? ""
    }

    private func extractTextFromImage(data: Data) async throws -> String {
        guard let uiImage = UIImage(data: data),
              let cgImage = uiImage.cgImage else {
            return ""
        }

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                let text = (request.results as? [VNRecognizedTextObservation])?
                    .compactMap { $0.topCandidates(1).first?.string }
                    .joined(separator: "\n") ?? ""
                continuation.resume(returning: text)
            }
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["en-US", "it-IT", "de-DE"]
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}
