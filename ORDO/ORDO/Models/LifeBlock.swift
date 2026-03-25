import Foundation
import SwiftData

@Model
final class LifeBlock {
    var id: UUID
    var title: String
    var categoryRaw: String
    var recurrenceData: Data?
    var startTime: Date
    var endTime: Date
    var isFlexible: Bool
    var notes: String?

    var category: LifeCategory {
        get { LifeCategory(rawValue: categoryRaw) ?? .personal }
        set { categoryRaw = newValue.rawValue }
    }

    var recurrence: Recurrence? {
        get {
            guard let data = recurrenceData else { return nil }
            return try? JSONDecoder().decode(Recurrence.self, from: data)
        }
        set {
            recurrenceData = try? JSONEncoder().encode(newValue)
        }
    }

    var durationMinutes: Int {
        Int(endTime.timeIntervalSince(startTime) / 60)
    }

    init(
        id: UUID = UUID(),
        title: String,
        category: LifeCategory = .personal,
        recurrence: Recurrence? = nil,
        startTime: Date,
        endTime: Date,
        isFlexible: Bool = false,
        notes: String? = nil
    ) {
        self.id = id
        self.title = title
        self.categoryRaw = category.rawValue
        self.startTime = startTime
        self.endTime = endTime
        self.isFlexible = isFlexible
        self.notes = notes
        self.recurrenceData = try? JSONEncoder().encode(recurrence)
    }
}
