import SwiftUI
import SwiftData

@main
struct ORDOApp: App {
    @AppStorage(AppConstants.appearanceModeKey) private var appearanceMode = 0
    @StateObject private var schedulerEngine = SchedulerEngine()

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Course.self,
            Assignment.self,
            Subtask.self,
            Material.self,
            WeeklySlot.self,
            LifeBlock.self,
            StudySession.self,
            ReminderConfig.self,
            ExtractedDate.self
        ])
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .none
        )
        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(colorScheme)
                .environmentObject(schedulerEngine)
                .onAppear {
                    Task {
                        await NotificationManager.shared.requestPermission()
                    }
                    CalendarSyncService.shared.checkAuthorization()
                }
        }
        .modelContainer(sharedModelContainer)
    }

    private var colorScheme: ColorScheme? {
        switch appearanceMode {
        case 1: return .light
        case 2: return .dark
        default: return nil
        }
    }
}
