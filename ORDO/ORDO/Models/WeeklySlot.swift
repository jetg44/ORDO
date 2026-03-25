import Foundation
import SwiftData

@Model
final class WeeklySlot {
    var id: UUID
    var dayOfWeek: Int
    var startTime: Date
    var endTime: Date
    var location: String?
    var course: Course?

    init(
        id: UUID = UUID(),
        dayOfWeek: Int,
        startTime: Date,
        endTime: Date,
        location: String? = nil,
        course: Course? = nil
    ) {
        self.id = id
        self.dayOfWeek = dayOfWeek
        self.startTime = startTime
        self.endTime = endTime
        self.location = location
        self.course = course
    }
}
