import Foundation

enum AppConstants {
    static let defaultWakeHour = 7
    static let defaultWakeMinute = 0
    static let defaultSleepHour = 23
    static let defaultSleepMinute = 0
    static let defaultSessionMinutes = 60
    static let minimumSessionMinutes = 30
    static let maximumSessionMinutes = 180
    static let schedulerDebounceSeconds: TimeInterval = 2.0
    static let studySessionReminderMinutesBefore = 15
    static let onboardingCompletedKey = "onboardingCompleted"
    static let wakeTimeHourKey = "wakeTimeHour"
    static let wakeTimeMinuteKey = "wakeTimeMinute"
    static let sleepTimeHourKey = "sleepTimeHour"
    static let sleepTimeMinuteKey = "sleepTimeMinute"
    static let defaultSessionLengthKey = "defaultSessionLength"
    static let notificationsEnabledKey = "notificationsEnabled"
    static let iCloudSyncEnabledKey = "iCloudSyncEnabled"
    static let appearanceModeKey = "appearanceMode"
    static let dailyBriefingHourKey = "dailyBriefingHour"
    static let dailyBriefingMinuteKey = "dailyBriefingMinute"
}
