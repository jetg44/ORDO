import SwiftUI
import SwiftData

@Observable
final class TaskViewModel {
    var filterCourse: Course?
    var filterPriority: Priority?
    var sortMode: SortMode = .deadline
    var searchText: String = ""

    enum SortMode: String, CaseIterable {
        case deadline = "Deadline"
        case priority = "Priority"
        case effort = "Effort"
    }

    func todoAssignments(from assignments: [Assignment]) -> [Assignment] {
        applyFilters(assignments.filter { $0.status == .notStarted })
    }

    func inProgressAssignments(from assignments: [Assignment]) -> [Assignment] {
        applyFilters(assignments.filter { $0.status == .inProgress })
    }

    func doneAssignments(from assignments: [Assignment]) -> [Assignment] {
        applyFilters(assignments.filter { $0.status == .done })
    }

    private func applyFilters(_ assignments: [Assignment]) -> [Assignment] {
        var result = assignments

        if let course = filterCourse {
            result = result.filter { $0.course?.id == course.id }
        }

        if let priority = filterPriority {
            result = result.filter { $0.priority == priority }
        }

        if !searchText.isEmpty {
            result = result.filter { $0.title.localizedCaseInsensitiveContains(searchText) }
        }

        switch sortMode {
        case .deadline:
            result.sort { $0.dueDate < $1.dueDate }
        case .priority:
            result.sort { $0.priority > $1.priority }
        case .effort:
            result.sort { $0.estimatedMinutes > $1.estimatedMinutes }
        }

        return result
    }

    func markDone(_ assignment: Assignment) {
        assignment.status = .done
        HapticService.success()
    }

    func snooze(_ assignment: Assignment) {
        assignment.dueDate = assignment.dueDate.adding(days: 1)
        HapticService.light()
    }

    func moveToInProgress(_ assignment: Assignment) {
        assignment.status = .inProgress
        HapticService.light()
    }
}
