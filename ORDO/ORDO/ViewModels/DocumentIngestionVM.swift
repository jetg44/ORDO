import SwiftUI
import SwiftData
import UniformTypeIdentifiers

@Observable
final class DocumentIngestionVM {
    var isProcessing = false
    var extractedText: String = ""
    var extractedDates: [DateExtractionResult] = []
    var selectedCourse: Course?
    var errorMessage: String?
    var showingFilePicker = false
    var showingResults = false

    func processDocument(data: Data, fileName: String, fileType: FileType, course: Course?, context: ModelContext) async {
        isProcessing = true
        errorMessage = nil
        selectedCourse = course

        do {
            let text = try await DocumentParser.shared.extractText(from: data, fileType: fileType)
            extractedText = text

            let dates = NLPDateExtractor.shared.extractDates(from: text)
            extractedDates = dates

            let material = Material(
                fileName: fileName,
                fileType: fileType,
                fileData: data,
                extractedText: text,
                course: course
            )
            context.insert(material)

            for result in dates {
                let extracted = ExtractedDate(
                    dateValue: result.date,
                    contextSnippet: result.snippet,
                    confidence: result.confidence,
                    material: material
                )
                context.insert(extracted)
                material.extractedDates.append(extracted)
            }

            try context.save()
            showingResults = true
        } catch {
            errorMessage = "Failed to process document: \(error.localizedDescription)"
        }

        isProcessing = false
    }

    func createAssignmentFromDate(
        _ result: DateExtractionResult,
        title: String,
        course: Course?,
        context: ModelContext
    ) {
        let assignment = Assignment(
            title: title,
            course: course,
            dueDate: result.date,
            estimatedMinutes: AppConstants.defaultSessionMinutes,
            priority: result.confidence > 0.8 ? .high : .medium
        )
        context.insert(assignment)

        let reminder = ReminderConfig(type: .daysBefore(1), assignment: assignment)
        context.insert(reminder)
        assignment.reminders.append(reminder)

        if let course = course {
            course.assignments.append(assignment)
        }

        try? context.save()
        HapticService.success()
    }

    func fileTypeFromURL(_ url: URL) -> FileType {
        let ext = url.pathExtension.lowercased()
        switch ext {
        case "pdf": return .pdf
        case "docx", "doc": return .docx
        case "jpg", "jpeg", "png", "heic": return .image
        default: return .other
        }
    }

    func supportedTypes() -> [UTType] {
        [.pdf, .plainText, .image, .data]
    }
}
