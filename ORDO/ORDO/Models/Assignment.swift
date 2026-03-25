import Foundation
import SwiftData

@Model
final class Assignment {
    var id: UUID
    var title: String
    var course: Course?
    var dueDate: Date
    var estimatedMinutes: Int
    var priorityRaw: String
    var statusRaw: String
    var notes: String?

    @Relationship(deleteRule: .cascade, inverse: \Subtask.assignment)
    var subtasks: [Subtask]

    @Relationship(deleteRule: .cascade, inverse: \ReminderConfig.assignment)
    var reminders: [ReminderConfig]

    @Relationship(deleteRule: .cascade, inverse: \StudySession.assignment)
    var studySessions: [StudySession]

    @Relationship(deleteRule: .nullify, inverse: \ExtractedDate.linkedAssignment)
    var linkedExtractedDates: [ExtractedDate]

    var priority: Priority {
        get { Priority(rawValue: priorityRaw) ?? .medium }
        set { priorityRaw = newValue.rawValue }
    }

    var status: Status {
        get { Status(rawValue: statusRaw) ?? .notStarted }
        set { statusRaw = newValue.rawValue }
    }

    var subtaskProgress: Double {
        guard !subtasks.isEmpty else { return 0 }
        let done = subtasks.filter(\.isDone).count
        return Double(done) / Double(subtasks.count)
    }

    var minutesAlreadyScheduled: Int {
        studySessions.reduce(0) { total, session in
            let duration = session.scheduledEnd.timeIntervalSince(session.scheduledStart)
            return total + Int(duration / 60)
        }
    }

    var remainingMinutes: Int {
        max(0, estimatedMinutes - minutesAlreadyScheduled)
    }

    var daysUntilDue: Int {
        Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: Calendar.current.startOfDay(for: dueDate)).day ?? 0
    }

    var isOverdue: Bool {
        status != .done && dueDate < Date()
    }

    init(
        id: UUID = UUID(),
        title: String,
        course: Course? = nil,
        dueDate: Date,
        estimatedMinutes: Int = 60,
        priority: Priority = .medium,
        status: Status = .notStarted,
        notes: String? = nil,
        subtasks: [Subtask] = [],
        reminders: [ReminderConfig] = [],
        studySessions: [StudySession] = [],
        linkedExtractedDates: [ExtractedDate] = []
    ) {
        self.id = id
        self.title = title
        self.course = course
        self.dueDate = dueDate
        self.estimatedMinutes = estimatedMinutes
        self.priorityRaw = priority.rawValue
        self.statusRaw = status.rawValue
        self.notes = notes
        self.subtasks = subtasks
        self.reminders = reminders
        self.studySessions = studySessions
        self.linkedExtractedDates = linkedExtractedDates
    }
}
