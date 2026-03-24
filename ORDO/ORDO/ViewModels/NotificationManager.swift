import UserNotifications
import SwiftUI

final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()
    @Published var isAuthorized = false

    private init() {
        checkAuthorization()
    }

    func checkAuthorization() {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                self?.isAuthorized = settings.authorizationStatus == .authorized
            }
        }
    }

    func requestPermission() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .badge, .sound])
            await MainActor.run { isAuthorized = granted }
            return granted
        } catch {
            return false
        }
    }

    func scheduleAssignmentReminder(assignment: Assignment, reminderConfig: ReminderConfig) {
        guard reminderConfig.isEnabled else { return }

        let content = UNMutableNotificationContent()
        content.title = "Assignment Due"
        content.body = "\(assignment.title) — \(assignment.course?.name ?? "No Course")"
        content.sound = .default
        content.categoryIdentifier = "ASSIGNMENT_REMINDER"

        let triggerDate: Date
        switch reminderConfig.type {
        case .atDeadline:
            triggerDate = assignment.dueDate
        case .daysBefore(let days):
            triggerDate = Calendar.current.date(byAdding: .day, value: -days, to: assignment.dueDate) ?? assignment.dueDate
        case .custom(let date):
            triggerDate = date
        }

        guard triggerDate > Date() else { return }

        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)

        let request = UNNotificationRequest(
            identifier: "assignment-\(assignment.id.uuidString)-\(reminderConfig.id.uuidString)",
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request)
    }

    func scheduleStudySessionReminder(session: StudySession) {
        let content = UNMutableNotificationContent()
        content.title = "Study Session in 15 min"
        content.body = session.assignment?.title ?? "Time to study"
        content.sound = .default

        let reminderDate = session.scheduledStart.adding(minutes: -AppConstants.studySessionReminderMinutesBefore)
        guard reminderDate > Date() else { return }

        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminderDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)

        let request = UNNotificationRequest(
            identifier: "session-\(session.id.uuidString)",
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request)
    }

    func scheduleDailyBriefing(lectureCount: Int, gymCount: Int, studyBlockCount: Int, urgentAssignment: String?) {
        let content = UNMutableNotificationContent()
        content.title = "Good Morning"

        var body = "Today: \(lectureCount) lecture\(lectureCount == 1 ? "" : "s"), \(studyBlockCount) study block\(studyBlockCount == 1 ? "" : "s")"
        if gymCount > 0 {
            body += ", \(gymCount) gym session\(gymCount == 1 ? "" : "s")"
        }
        if let urgent = urgentAssignment {
            body += ". \(urgent) due tomorrow!"
        }
        content.body = body
        content.sound = .default

        let hour = UserDefaults.standard.object(forKey: AppConstants.dailyBriefingHourKey) as? Int ?? 7
        let minute = UserDefaults.standard.object(forKey: AppConstants.dailyBriefingMinuteKey) as? Int ?? 30

        var components = DateComponents()
        components.hour = hour
        components.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)

        let request = UNNotificationRequest(
            identifier: "daily-briefing",
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request)
    }

    func scheduleOverdueAlert(assignment: Assignment) {
        let content = UNMutableNotificationContent()
        content.title = "Overdue Assignment"
        content.body = "\(assignment.title) is past its deadline!"
        content.sound = .default
        content.badge = 1

        let triggerDate = assignment.dueDate.adding(minutes: 60)
        guard triggerDate > Date() else { return }

        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)

        let request = UNNotificationRequest(
            identifier: "overdue-\(assignment.id.uuidString)",
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request)
    }

    func removeAllPending() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    func removePending(identifiers: [String]) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
    }
}
