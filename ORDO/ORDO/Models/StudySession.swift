import Foundation
import SwiftData

@Model
final class StudySession {
    var id: UUID
    var assignment: Assignment?
    var scheduledStart: Date
    var scheduledEnd: Date
    var isCompleted: Bool
    var focusScore: Int?

    var durationMinutes: Int {
        Int(scheduledEnd.timeIntervalSince(scheduledStart) / 60)
    }

    init(
        id: UUID = UUID(),
        assignment: Assignment? = nil,
        scheduledStart: Date,
        scheduledEnd: Date,
        isCompleted: Bool = false,
        focusScore: Int? = nil
    ) {
        self.id = id
        self.assignment = assignment
        self.scheduledStart = scheduledStart
        self.scheduledEnd = scheduledEnd
        self.isCompleted = isCompleted
        self.focusScore = focusScore
    }
}
