import SwiftUI
import SwiftData

@Observable
final class AnalyticsViewModel {
    var timeRange: TimeRange = .week

    enum TimeRange: String, CaseIterable {
        case week = "Week"
        case month = "Month"
    }

    struct StudyHoursData: Identifiable {
        let id = UUID()
        let courseName: String
        let courseColor: String
        let hours: Double
    }

    struct CompletionData {
        let completed: Int
        let overdue: Int
        let pending: Int
    }

    struct HeatmapEntry: Identifiable {
        let id = UUID()
        let dayOfWeek: Int
        let hour: Int
        let minutes: Double
    }

    func studyHoursByCourse(sessions: [StudySession], courses: [Course]) -> [StudyHoursData] {
        let dateRange = dateRangeForTimeRange()
        let filteredSessions = sessions.filter {
            $0.isCompleted &&
            $0.scheduledStart >= dateRange.start &&
            $0.scheduledStart <= dateRange.end
        }

        var hoursMap: [UUID: (name: String, color: String, minutes: Int)] = [:]

        for course in courses {
            hoursMap[course.id] = (course.name, course.color, 0)
        }

        for session in filteredSessions {
            if let course = session.assignment?.course {
                let existing = hoursMap[course.id] ?? (course.name, course.color, 0)
                hoursMap[course.id] = (existing.name, existing.color, existing.minutes + session.durationMinutes)
            }
        }

        return hoursMap.values
            .map { StudyHoursData(courseName: $0.name, courseColor: $0.color, hours: Double($0.minutes) / 60.0) }
            .filter { $0.hours > 0 }
            .sorted { $0.hours > $1.hours }
    }

    func completionData(assignments: [Assignment]) -> CompletionData {
        let dateRange = dateRangeForTimeRange()
        let filtered = assignments.filter { $0.dueDate >= dateRange.start && $0.dueDate <= dateRange.end }

        let completed = filtered.filter { $0.status == .done }.count
        let overdue = filtered.filter { $0.isOverdue }.count
        let pending = filtered.count - completed - overdue

        return CompletionData(completed: completed, overdue: overdue, pending: pending)
    }

    func productivityHeatmap(sessions: [StudySession]) -> [HeatmapEntry] {
        let dateRange = dateRangeForTimeRange()
        let filteredSessions = sessions.filter {
            $0.isCompleted &&
            $0.scheduledStart >= dateRange.start &&
            $0.scheduledStart <= dateRange.end
        }

        var heatmap: [String: Double] = [:]

        for session in filteredSessions {
            let cal = Calendar.current
            let dayOfWeek = session.scheduledStart.dayOfWeekNumber
            let hour = cal.component(.hour, from: session.scheduledStart)
            let key = "\(dayOfWeek)-\(hour)"
            heatmap[key, default: 0] += Double(session.durationMinutes)
        }

        var entries: [HeatmapEntry] = []
        for day in 1...7 {
            for hour in 6...22 {
                let key = "\(day)-\(hour)"
                entries.append(HeatmapEntry(
                    dayOfWeek: day,
                    hour: hour,
                    minutes: heatmap[key] ?? 0
                ))
            }
        }

        return entries
    }

    func gymStreak(lifeBlocks: [LifeBlock]) -> Int {
        let gymBlocks = lifeBlocks
            .filter { $0.category == .gym }
            .sorted { $0.startTime > $1.startTime }

        guard !gymBlocks.isEmpty else { return 0 }

        var streak = 0
        var checkDate = Date().startOfDay

        while true {
            let hasGym = gymBlocks.contains { $0.startTime.isSameDay(as: checkDate) }
            if hasGym {
                streak += 1
                checkDate = checkDate.adding(days: -1)
            } else {
                break
            }
        }

        return streak
    }

    func totalStudyHours(sessions: [StudySession]) -> Double {
        let dateRange = dateRangeForTimeRange()
        let minutes = sessions
            .filter { $0.isCompleted && $0.scheduledStart >= dateRange.start && $0.scheduledStart <= dateRange.end }
            .reduce(0) { $0 + $1.durationMinutes }
        return Double(minutes) / 60.0
    }

    func mostProductiveDay(sessions: [StudySession]) -> String? {
        let dateRange = dateRangeForTimeRange()
        let filtered = sessions.filter {
            $0.isCompleted && $0.scheduledStart >= dateRange.start && $0.scheduledStart <= dateRange.end
        }

        var dayMinutes: [Int: Int] = [:]
        for session in filtered {
            let day = session.scheduledStart.dayOfWeekNumber
            dayMinutes[day, default: 0] += session.durationMinutes
        }

        guard let bestDay = dayMinutes.max(by: { $0.value < $1.value }) else { return nil }
        let formatter = DateFormatter()
        let dayIndex = bestDay.key == 7 ? 0 : bestDay.key
        return formatter.weekdaySymbols[dayIndex]
    }

    private func dateRangeForTimeRange() -> (start: Date, end: Date) {
        let now = Date()
        switch timeRange {
        case .week:
            return (now.startOfWeek, now.endOfWeek)
        case .month:
            let start = Calendar.current.date(byAdding: .month, value: -1, to: now)!
            return (start, now)
        }
    }
}
