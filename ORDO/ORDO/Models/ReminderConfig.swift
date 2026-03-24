import Foundation
import SwiftData

@Model
final class ReminderConfig {
    var id: UUID
    var reminderTypeData: Data
    var isEnabled: Bool
    var assignment: Assignment?

    var type: ReminderType {
        get {
            (try? JSONDecoder().decode(ReminderType.self, from: reminderTypeData)) ?? .atDeadline
        }
        set {
            reminderTypeData = (try? JSONEncoder().encode(newValue)) ?? Data()
        }
    }

    init(
        id: UUID = UUID(),
        type: ReminderType = .atDeadline,
        isEnabled: Bool = true,
        assignment: Assignment? = nil
    ) {
        self.id = id
        self.reminderTypeData = (try? JSONEncoder().encode(type)) ?? Data()
        self.isEnabled = isEnabled
        self.assignment = assignment
    }
}
