import SwiftUI
import SwiftData

@Observable
final class CalendarViewModel {
    var selectedDate: Date = Date()
    var currentWeekStart: Date = Date().startOfWeek
    var visibleHourRange: ClosedRange<Int> = 7...23
    var zoomScale: CGFloat = 1.0

    private let calendar = Calendar.current

    var weekDates: [Date] {
        (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: currentWeekStart) }
    }

    func goToToday() {
        selectedDate = Date()
        currentWeekStart = Date().startOfWeek
    }

    func nextWeek() {
        currentWeekStart = calendar.date(byAdding: .day, value: 7, to: currentWeekStart) ?? currentWeekStart
    }

    func previousWeek() {
        currentWeekStart = calendar.date(byAdding: .day, value: -7, to: currentWeekStart) ?? currentWeekStart
    }

    func lecturesForDay(_ date: Date, slots: [WeeklySlot]) -> [WeeklySlot] {
        let dayOfWeek = date.dayOfWeekNumber
        return slots.filter { $0.dayOfWeek == dayOfWeek }
    }

    func sessionsForDay(_ date: Date, sessions: [StudySession]) -> [StudySession] {
        sessions.filter { $0.scheduledStart.isSameDay(as: date) }
    }

    func lifeBlocksForDay(_ date: Date, blocks: [LifeBlock]) -> [LifeBlock] {
        blocks.filter { block in
            if block.startTime.isSameDay(as: date) { return true }
            guard let recurrence = block.recurrence else { return false }
            let dayOfWeek = date.dayOfWeekNumber
            switch recurrence {
            case .daily: return true
            case .weekly(let days): return days.contains(dayOfWeek)
            case .custom(let interval):
                let diff = calendar.dateComponents([.day], from: block.startTime.startOfDay, to: date).day ?? 0
                return diff >= 0 && diff % interval == 0
            }
        }
    }

    func deadlinesForDay(_ date: Date, assignments: [Assignment]) -> [Assignment] {
        assignments.filter { $0.dueDate.isSameDay(as: date) && $0.status != .done }
    }

    func adjustZoom(_ scale: CGFloat) {
        zoomScale = max(0.5, min(2.0, scale))
    }

    func hourHeight(for baseHeight: CGFloat) -> CGFloat {
        baseHeight * zoomScale
    }

    func yOffset(for date: Date, baseHourHeight: CGFloat) -> CGFloat {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        let hour = CGFloat(components.hour ?? 0)
        let minute = CGFloat(components.minute ?? 0)
        let startHour = CGFloat(visibleHourRange.lowerBound)
        return (hour - startHour + minute / 60.0) * hourHeight(for: baseHourHeight)
    }

    func blockHeight(start: Date, end: Date, baseHourHeight: CGFloat) -> CGFloat {
        let duration = end.timeIntervalSince(start) / 3600.0
        return CGFloat(duration) * hourHeight(for: baseHourHeight)
    }
}
