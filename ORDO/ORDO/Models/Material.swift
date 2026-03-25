import Foundation
import SwiftData

@Model
final class Material {
    var id: UUID
    var fileName: String
    var fileTypeRaw: String
    var fileData: Data
    var uploadDate: Date
    var extractedText: String?
    var course: Course?

    @Relationship(deleteRule: .cascade, inverse: \ExtractedDate.material)
    var extractedDates: [ExtractedDate]

    var fileType: FileType {
        get { FileType(rawValue: fileTypeRaw) ?? .other }
        set { fileTypeRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        fileName: String,
        fileType: FileType = .other,
        fileData: Data = Data(),
        uploadDate: Date = Date(),
        extractedText: String? = nil,
        course: Course? = nil,
        extractedDates: [ExtractedDate] = []
    ) {
        self.id = id
        self.fileName = fileName
        self.fileTypeRaw = fileType.rawValue
        self.fileData = fileData
        self.uploadDate = uploadDate
        self.extractedText = extractedText
        self.course = course
        self.extractedDates = extractedDates
    }
}
