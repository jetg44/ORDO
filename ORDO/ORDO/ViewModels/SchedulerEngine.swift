import Foundation
import SwiftData

struct TimeSlot: Equatable {
    let start: Date
    let end: Date

    var durationMinutes: Int {
        Int(end.timeIntervalSince(start) / 60)
    }

    func split(at duration: Int) -> (TimeSlot, TimeSlot?) {
        let splitDate = start.adding(minutes: duration)
        let first = TimeSlot(start: start, end: splitDate)
        if splitDate < end {
            let remaining = TimeSlot(start: splitDate, end: end)
            return (first, remaining.durationMinutes >= AppConstants.minimumSessionMinutes ? remaining : nil)
        }
        return (first, nil)
    }
}

final class SchedulerEngine: ObservableObject {
    @Published var generatedSessions: [StudySession] = []

    private let calendar = Calendar.current
    private var debounceTimer: Timer?

    var wakeHour: Int {
        UserDefaults.standard.object(forKey: AppConstants.wakeTimeHourKey) as? Int ?? AppConstants.defaultWakeHour
    }
    var wakeMinute: Int {
        UserDefaults.standard.object(forKey: AppConstants.wakeTimeMinuteKey) as? Int ?? AppConstants.defaultWakeMinute
    }
    var sleepHour: Int {
        UserDefaults.standard.object(forKey: AppConstants.sleepTimeHourKey) as? Int ?? AppConstants.defaultSleepHour
    }
    var sleepMinute: Int {
        UserDefaults.standard.object(forKey: AppConstants.sleepTimeMinuteKey) as? Int ?? AppConstants.defaultSleepMinute
    }
    var defaultSessionLength: Int {
        UserDefaults.standard.object(forKey: AppConstants.defaultSessionLengthKey) as? Int ?? AppConstants.defaultSessionMinutes
    }

    func scheduleWithDebounce(
        assignments: [Assignment],
        weeklySlots: [WeeklySlot],
        lifeBlocks: [LifeBlock],
        existingSessions: [StudySession],
        context: ModelContext
    ) {
        debounceTimer?.invalidate()
        debounceTimer = Timer.scheduledTimer(withTimeInterval: AppConstants.schedulerDebounceSeconds, repeats: false) { [weak self] _ in
            self?.generateSchedule(
                assignments: assignments,
                weeklySlots: weeklySlots,
                lifeBlocks: lifeBlocks,
                existingSessions: existingSessions,
                context: context
            )
        }
    }

    func generateSchedule(
        assignments: [Assignment],
        weeklySlots: [WeeklySlot],
        lifeBlocks: [LifeBlock],
        existingSessions: [StudySession],
        context: ModelContext
    ) {
        let pendingAssignments = assignments
            .filter { $0.status != .done && $0.remainingMinutes > 0 }
            .sorted { a, b in
                if a.dueDate != b.dueDate {
                    return a.dueDate < b.dueDate
                }
                return a.priority > b.priority
            }

        guard !pendingAssignments.isEmpty else {
            generatedSessions = []
            return
        }

        let today = Date().startOfDay
        let schedulingHorizon = calendar.date(byAdding: .day, value: 14, to: today)!

        for session in existingSessions where !session.isCompleted {
            if session.scheduledStart > Date() {
                context.delete(session)
            }
        }

        var allNewSessions: [StudySession] = []

        for day in 0..<14 {
            guard let currentDay = calendar.date(byAdding: .day, value: day, to: today) else { continue }
            if currentDay > schedulingHorizon { break }

            let fixedBlocks = collectFixedBlocks(for: currentDay, weeklySlots: weeklySlots, lifeBlocks: lifeBlocks)
            let availableSlots = findAvailableSlots(on: currentDay, fixedBlocks: fixedBlocks)

            var remainingSlots = availableSlots

            for assignment in pendingAssignments {
                let alreadyScheduledForThis = allNewSessions
                    .filter { $0.assignment?.id == assignment.id }
                    .reduce(0) { $0 + $1.durationMinutes }
                let totalExistingCompleted = existingSessions
                    .filter { $0.assignment?.id == assignment.id && $0.isCompleted }
                    .reduce(0) { $0 + $1.durationMinutes }
                let remaining = assignment.estimatedMinutes - alreadyScheduledForThis - totalExistingCompleted
                guard remaining > 0 else { continue }

                let daysUntilDue = calendar.dateComponents([.day], from: currentDay, to: assignment.dueDate).day ?? 0
                guard daysUntilDue > 0 else { continue }

                let minutesPerDay = max(
                    AppConstants.minimumSessionMinutes,
                    min(remaining / max(daysUntilDue, 1), AppConstants.maximumSessionMinutes)
                )
                let targetToday = min(minutesPerDay, remaining)

                var scheduledToday = 0
                var updatedSlots: [TimeSlot] = []

                for slot in remainingSlots {
                    if scheduledToday >= targetToday {
                        updatedSlots.append(slot)
                        continue
                    }

                    let needed = targetToday - scheduledToday
                    let sessionLength = min(needed, min(slot.durationMinutes, AppConstants.maximumSessionMinutes))

                    if sessionLength >= AppConstants.minimumSessionMinutes {
                        let (used, leftover) = slot.split(at: sessionLength)
                        let session = StudySession(
                            assignment: assignment,
                            scheduledStart: used.start,
                            scheduledEnd: used.end
                        )
                        allNewSessions.append(session)
                        context.insert(session)
                        scheduledToday += sessionLength

                        if let leftover = leftover {
                            updatedSlots.append(leftover)
                        }
                    } else {
                        updatedSlots.append(slot)
                    }
                }

                remainingSlots = updatedSlots
            }
        }

        try? context.save()
        generatedSessions = allNewSessions
    }

    private func collectFixedBlocks(for date: Date, weeklySlots: [WeeklySlot], lifeBlocks: [LifeBlock]) -> [(start: Date, end: Date)] {
        var blocks: [(start: Date, end: Date)] = []
        let dayOfWeek = date.dayOfWeekNumber

        for slot in weeklySlots where slot.dayOfWeek == dayOfWeek {
            let start = slot.startTime.timeOnDate(date)
            let end = slot.endTime.timeOnDate(date)
            blocks.append((start, end))
        }

        for block in lifeBlocks where !block.isFlexible {
            if block.startTime.isSameDay(as: date) {
                blocks.append((block.startTime, block.endTime))
                continue
            }

            if let recurrence = block.recurrence {
                switch recurrence {
                case .daily:
                    let start = block.startTime.timeOnDate(date)
                    let end = block.endTime.timeOnDate(date)
                    blocks.append((start, end))
                case .weekly(let days):
                    if days.contains(dayOfWeek) {
                        let start = block.startTime.timeOnDate(date)
                        let end = block.endTime.timeOnDate(date)
                        blocks.append((start, end))
                    }
                case .custom(let interval):
                    let daysDiff = calendar.dateComponents([.day], from: block.startTime.startOfDay, to: date).day ?? 0
                    if daysDiff >= 0 && daysDiff % interval == 0 {
                        let start = block.startTime.timeOnDate(date)
                        let end = block.endTime.timeOnDate(date)
                        blocks.append((start, end))
                    }
                }
            }
        }

        return blocks.sorted { $0.start < $1.start }
    }

    func findAvailableSlots(on date: Date, fixedBlocks: [(start: Date, end: Date)]) -> [TimeSlot] {
        let wakeTime = calendar.date(bySettingHour: wakeHour, minute: wakeMinute, second: 0, of: date)!
        let sleepTime = calendar.date(bySettingHour: sleepHour, minute: sleepMinute, second: 0, of: date)!

        guard wakeTime < sleepTime else { return [] }

        let sortedBlocks = fixedBlocks.sorted { $0.start < $1.start }
        var slots: [TimeSlot] = []
        var currentStart = wakeTime

        for block in sortedBlocks {
            let blockStart = max(block.start, wakeTime)
            let blockEnd = min(block.end, sleepTime)

            if currentStart < blockStart {
                let gap = TimeSlot(start: currentStart, end: blockStart)
                if gap.durationMinutes >= AppConstants.minimumSessionMinutes {
                    slots.append(gap)
                }
            }
            currentStart = max(currentStart, blockEnd)
        }

        if currentStart < sleepTime {
            let gap = TimeSlot(start: currentStart, end: sleepTime)
            if gap.durationMinutes >= AppConstants.minimumSessionMinutes {
                slots.append(gap)
            }
        }

        return slots
    }
}
