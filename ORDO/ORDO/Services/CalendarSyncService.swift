import EventKit
import SwiftUI

final class CalendarSyncService: ObservableObject {
    static let shared = CalendarSyncService()
    private let eventStore = EKEventStore()
    @Published var isAuthorized = false

    private init() {
        checkAuthorization()
    }

    func checkAuthorization() {
        let status = EKEventStore.authorizationStatus(for: .event)
        isAuthorized = status == .fullAccess || status == .authorized
    }

    func requestAccess() async -> Bool {
        do {
            if #available(iOS 17.0, *) {
                let granted = try await eventStore.requestFullAccessToEvents()
                await MainActor.run { isAuthorized = granted }
                return granted
            } else {
                let granted = try await eventStore.requestAccess(to: .event)
                await MainActor.run { isAuthorized = granted }
                return granted
            }
        } catch {
            return false
        }
    }

    func syncStudySession(_ session: StudySession) {
        guard isAuthorized else { return }

        let event = EKEvent(eventStore: eventStore)
        event.title = "Study: \(session.assignment?.title ?? "Study Session")"
        event.startDate = session.scheduledStart
        event.endDate = session.scheduledEnd
        event.calendar = eventStore.defaultCalendarForNewEvents
        event.notes = "Auto-scheduled by ORDO"

        if let course = session.assignment?.course {
            event.title = "Study: \(course.name) — \(session.assignment?.title ?? "")"
        }

        let alarm = EKAlarm(relativeOffset: -TimeInterval(AppConstants.studySessionReminderMinutesBefore * 60))
        event.addAlarm(alarm)

        do {
            try eventStore.save(event, span: .thisEvent)
        } catch {
            print("Failed to save event: \(error.localizedDescription)")
        }
    }

    func syncLecture(course: Course, slot: WeeklySlot, for date: Date) {
        guard isAuthorized else { return }

        let event = EKEvent(eventStore: eventStore)
        event.title = course.name
        event.startDate = slot.startTime.timeOnDate(date)
        event.endDate = slot.endTime.timeOnDate(date)
        event.location = slot.location
        event.calendar = eventStore.defaultCalendarForNewEvents

        do {
            try eventStore.save(event, span: .thisEvent)
        } catch {
            print("Failed to save lecture event: \(error.localizedDescription)")
        }
    }

    func exportICS(sessions: [StudySession], lectures: [(Course, WeeklySlot, Date)]) -> URL? {
        var icsContent = "BEGIN:VCALENDAR\nVERSION:2.0\nPRODID:-//ORDO//EN\n"
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd'T'HHmmss"

        for session in sessions {
            icsContent += "BEGIN:VEVENT\n"
            icsContent += "DTSTART:\(formatter.string(from: session.scheduledStart))\n"
            icsContent += "DTEND:\(formatter.string(from: session.scheduledEnd))\n"
            icsContent += "SUMMARY:Study: \(session.assignment?.title ?? "Study")\n"
            icsContent += "END:VEVENT\n"
        }

        for (course, slot, date) in lectures {
            icsContent += "BEGIN:VEVENT\n"
            icsContent += "DTSTART:\(formatter.string(from: slot.startTime.timeOnDate(date)))\n"
            icsContent += "DTEND:\(formatter.string(from: slot.endTime.timeOnDate(date)))\n"
            icsContent += "SUMMARY:\(course.name)\n"
            if let location = slot.location {
                icsContent += "LOCATION:\(location)\n"
            }
            icsContent += "END:VEVENT\n"
        }

        icsContent += "END:VCALENDAR"

        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("ORDO_Calendar.ics")
        do {
            try icsContent.write(to: tempURL, atomically: true, encoding: .utf8)
            return tempURL
        } catch {
            return nil
        }
    }
}
