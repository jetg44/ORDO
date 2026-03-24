import Foundation
import SwiftData

@Model
final class ExtractedDate {
    var id: UUID
    var dateValue: Date
    var contextSnippet: String
    var confidence: Double
    var linkedAssignment: Assignment?
    var material: Material?

    init(
        id: UUID = UUID(),
        dateValue: Date,
        contextSnippet: String,
        confidence: Double = 0.0,
        linkedAssignment: Assignment? = nil,
        material: Material? = nil
    ) {
        self.id = id
        self.dateValue = dateValue
        self.contextSnippet = contextSnippet
        self.confidence = confidence
        self.linkedAssignment = linkedAssignment
        self.material = material
    }
}
