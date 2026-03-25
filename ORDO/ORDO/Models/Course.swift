import Foundation
import SwiftData

@Model
final class Course {
    var id: UUID
    var name: String
    var professor: String?
    var color: String

    @Relationship(deleteRule: .cascade, inverse: \WeeklySlot.course)
    var weeklySlots: [WeeklySlot]

    @Relationship(deleteRule: .cascade, inverse: \Assignment.course)
    var assignments: [Assignment]

    @Relationship(deleteRule: .cascade, inverse: \Material.course)
    var materials: [Material]

    init(
        id: UUID = UUID(),
        name: String,
        professor: String? = nil,
        color: String = "#6366F1",
        weeklySlots: [WeeklySlot] = [],
        assignments: [Assignment] = [],
        materials: [Material] = []
    ) {
        self.id = id
        self.name = name
        self.professor = professor
        self.color = color
        self.weeklySlots = weeklySlots
        self.assignments = assignments
        self.materials = materials
    }
}
