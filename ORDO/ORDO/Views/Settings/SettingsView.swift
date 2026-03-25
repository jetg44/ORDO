import SwiftUI

struct SettingsView: View {
    @AppStorage(AppConstants.wakeTimeHourKey) private var wakeHour = AppConstants.defaultWakeHour
    @AppStorage(AppConstants.wakeTimeMinuteKey) private var wakeMinute = AppConstants.defaultWakeMinute
    @AppStorage(AppConstants.sleepTimeHourKey) private var sleepHour = AppConstants.defaultSleepHour
    @AppStorage(AppConstants.sleepTimeMinuteKey) private var sleepMinute = AppConstants.defaultSleepMinute
    @AppStorage(AppConstants.defaultSessionLengthKey) private var defaultSessionLength = AppConstants.defaultSessionMinutes
    @AppStorage(AppConstants.notificationsEnabledKey) private var notificationsEnabled = true
    @AppStorage(AppConstants.iCloudSyncEnabledKey) private var iCloudSyncEnabled = false
    @AppStorage(AppConstants.appearanceModeKey) private var appearanceMode = 0
    @AppStorage(AppConstants.dailyBriefingHourKey) private var briefingHour = 7
    @AppStorage(AppConstants.dailyBriefingMinuteKey) private var briefingMinute = 30

    @State private var wakeTime = Date()
    @State private var sleepTime = Date()
    @State private var briefingTime = Date()
    @State private var showingExportShare = false
    @State private var exportURL: URL?

    @ObservedObject private var notificationManager = NotificationManager.shared
    @ObservedObject private var calendarSync = CalendarSyncService.shared
    @ObservedObject private var cloudSync = CloudSyncService.shared

    var body: some View {
        NavigationStack {
            List {
                scheduleSection
                studySection
                notificationSection
                syncSection
                appearanceSection
                exportSection
                aboutSection
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .onAppear(perform: loadTimes)
        }
    }

    private var scheduleSection: some View {
        Section("Schedule") {
            DatePicker("Wake Time", selection: $wakeTime, displayedComponents: .hourAndMinute)
                .onChange(of: wakeTime) { _, newValue in
                    let components = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                    wakeHour = components.hour ?? AppConstants.defaultWakeHour
                    wakeMinute = components.minute ?? AppConstants.defaultWakeMinute
                }
                .accessibilityLabel("Wake time")

            DatePicker("Sleep Time", selection: $sleepTime, displayedComponents: .hourAndMinute)
                .onChange(of: sleepTime) { _, newValue in
                    let components = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                    sleepHour = components.hour ?? AppConstants.defaultSleepHour
                    sleepMinute = components.minute ?? AppConstants.defaultSleepMinute
                }
                .accessibilityLabel("Sleep time")
        }
    }

    private var studySection: some View {
        Section("Study Sessions") {
            Stepper("Default length: \(defaultSessionLength) min", value: $defaultSessionLength, in: 15...180, step: 15)
                .accessibilityLabel("Default study session length: \(defaultSessionLength) minutes")
        }
    }

    private var notificationSection: some View {
        Section("Notifications") {
            Toggle("Enable Notifications", isOn: $notificationsEnabled)
                .onChange(of: notificationsEnabled) { _, newValue in
                    if newValue {
                        Task {
                            let granted = await notificationManager.requestPermission()
                            if !granted {
                                notificationsEnabled = false
                            }
                        }
                    }
                }
                .accessibilityLabel("Enable notifications")

            if notificationsEnabled {
                DatePicker("Daily Briefing Time", selection: $briefingTime, displayedComponents: .hourAndMinute)
                    .onChange(of: briefingTime) { _, newValue in
                        let components = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                        briefingHour = components.hour ?? 7
                        briefingMinute = components.minute ?? 30
                    }
                    .accessibilityLabel("Daily briefing notification time")
            }
        }
    }

    private var syncSection: some View {
        Section("Sync") {
            Toggle("Calendar Sync", isOn: .constant(calendarSync.isAuthorized))
                .onChange(of: calendarSync.isAuthorized) { _, _ in }
                .onTapGesture {
                    Task { await calendarSync.requestAccess() }
                }
                .accessibilityLabel("Calendar sync")

            Toggle("iCloud Sync", isOn: $iCloudSyncEnabled)
                .onChange(of: iCloudSyncEnabled) { _, newValue in
                    cloudSync.toggleSync(newValue)
                }
                .accessibilityLabel("iCloud sync")

            if case .error(let message) = cloudSync.syncStatus {
                Text(message)
                    .font(Theme.captionFont)
                    .foregroundStyle(Theme.danger)
            }
        }
    }

    private var appearanceSection: some View {
        Section("Appearance") {
            Picker("Theme", selection: $appearanceMode) {
                Text("System").tag(0)
                Text("Light").tag(1)
                Text("Dark").tag(2)
            }
            .accessibilityLabel("App theme")
        }
    }

    private var exportSection: some View {
        Section("Export") {
            Button(action: exportCalendar) {
                Label("Export Calendar as .ics", systemImage: "square.and.arrow.up")
            }
            .accessibilityLabel("Export calendar")
            .accessibilityHint("Exports all events as an ICS file")
        }
        .sheet(isPresented: $showingExportShare) {
            if let url = exportURL {
                ShareSheet(items: [url])
            }
        }
    }

    private var aboutSection: some View {
        Section("About") {
            HStack {
                Text("Version")
                Spacer()
                Text("1.0.0")
                    .foregroundStyle(Theme.textSecondary)
            }
            HStack {
                Text("Built with")
                Spacer()
                Text("SwiftUI + SwiftData")
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }

    private func loadTimes() {
        wakeTime = Date.timeFromComponents(hour: wakeHour, minute: wakeMinute)
        sleepTime = Date.timeFromComponents(hour: sleepHour, minute: sleepMinute)
        briefingTime = Date.timeFromComponents(hour: briefingHour, minute: briefingMinute)
    }

    private func exportCalendar() {
        let url = calendarSync.exportICS(sessions: [], lectures: [])
        if let url = url {
            exportURL = url
            showingExportShare = true
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
