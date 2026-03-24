import SwiftUI
import SwiftData

@Observable
final class CourseViewModel {
    var showingAddCourse = false
    var showingAddAssignment = false
    var selectedCourse: Course?

    func totalStudyHours(for course: Course, sessions: [StudySession]) -> Double {
        let courseSessions = sessions.filter { $0.assignment?.course?.id == course.id && $0.isCompleted }
        let totalMinutes = courseSessions.reduce(0) { $0 + $1.durationMinutes }
        return Double(totalMinutes) / 60.0
    }

    func upcomingAssignments(for course: Course) -> [Assignment] {
        course.assignments
            .filter { $0.status != .done && $0.dueDate > Date() }
            .sorted { $0.dueDate < $1.dueDate }
    }

    func overdueAssignments(for course: Course) -> [Assignment] {
        course.assignments
            .filter { $0.isOverdue }
            .sorted { $0.dueDate < $1.dueDate }
    }

    func completedAssignments(for course: Course) -> [Assignment] {
        course.assignments
            .filter { $0.status == .done }
            .sorted { $0.dueDate > $1.dueDate }
    }
}
