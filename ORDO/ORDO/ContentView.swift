import SwiftUI
import SwiftData

struct ContentView: View {
    @AppStorage(AppConstants.onboardingCompletedKey) private var onboardingCompleted = false
    @State private var selectedTab = 0
    @State private var showingOnboarding = false

    var body: some View {
        TabView(selection: $selectedTab) {
            WeekCalendarView()
                .tabItem {
                    Label("Calendar", systemImage: "calendar")
                }
                .tag(0)

            KanbanBoard()
                .tabItem {
                    Label("Tasks", systemImage: "checklist")
                }
                .tag(1)

            CourseListView()
                .tabItem {
                    Label("Courses", systemImage: "book.closed")
                }
                .tag(2)

            AnalyticsDashboard()
                .tabItem {
                    Label("Analytics", systemImage: "chart.bar")
                }
                .tag(3)
        }
        .tint(Theme.accent)
        .onAppear {
            if !onboardingCompleted {
                showingOnboarding = true
            }
        }
        .fullScreenCover(isPresented: $showingOnboarding) {
            OnboardingView(isPresented: $showingOnboarding)
        }
    }
}

struct OnboardingView: View {
    @Binding var isPresented: Bool
    @AppStorage(AppConstants.onboardingCompletedKey) private var onboardingCompleted = false
    @Environment(\.modelContext) private var context

    @State private var currentPage = 0
    @State private var wakeTime = Date.timeFromComponents(hour: 7, minute: 0)
    @State private var sleepTime = Date.timeFromComponents(hour: 23, minute: 0)
    @State private var courseName = ""
    @State private var courseColor = Theme.coursePalette[0]

    var body: some View {
        VStack {
            TabView(selection: $currentPage) {
                welcomePage.tag(0)
                schedulePage.tag(1)
                coursePage.tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .animation(Theme.springAnimation, value: currentPage)
        }
        .background(Theme.background)
    }

    private var welcomePage: some View {
        VStack(spacing: Theme.spacing * 2) {
            Spacer()

            Image(systemName: "calendar.badge.clock")
                .font(.system(size: 72))
                .foregroundStyle(Theme.accent)

            Text("Welcome to ORDO")
                .font(Theme.largeTitleFont)

            Text("Your intelligent academic\n& life organizer")
                .font(Theme.bodyFont)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)

            Spacer()

            nextButton { currentPage = 1 }
        }
        .padding(Theme.spacing * 2)
    }

    private var schedulePage: some View {
        VStack(spacing: Theme.spacing * 2) {
            Spacer()

            Image(systemName: "clock.fill")
                .font(.system(size: 48))
                .foregroundStyle(Theme.accent)

            Text("Set Your Schedule")
                .font(Theme.titleFont)

            Text("When do you wake up and go to sleep?\nORDO won't schedule anything outside these hours.")
                .font(Theme.bodyFont)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)

            VStack(spacing: Theme.spacing) {
                DatePicker("Wake Time", selection: $wakeTime, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.compact)
                    .accessibilityLabel("Wake time")

                DatePicker("Sleep Time", selection: $sleepTime, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.compact)
                    .accessibilityLabel("Sleep time")
            }
            .padding(Theme.spacing)
            .cardStyle()

            Spacer()

            nextButton {
                saveSchedule()
                currentPage = 2
            }
        }
        .padding(Theme.spacing * 2)
    }

    private var coursePage: some View {
        VStack(spacing: Theme.spacing * 2) {
            Spacer()

            Image(systemName: "book.closed.fill")
                .font(.system(size: 48))
                .foregroundStyle(Theme.accent)

            Text("Add Your First Course")
                .font(Theme.titleFont)

            Text("You can always add more later.")
                .font(Theme.bodyFont)
                .foregroundStyle(Theme.textSecondary)

            VStack(spacing: Theme.spacing) {
                TextField("Course Name (e.g. Change Management)", text: $courseName)
                    .textFieldStyle(.plain)
                    .padding(Theme.smallSpacing)
                    .background(Theme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.smallCornerRadius))
                    .accessibilityLabel("Course name")

                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 10) {
                    ForEach(Theme.coursePalette, id: \.self) { color in
                        Circle()
                            .fill(Color(hex: color))
                            .frame(width: 32, height: 32)
                            .overlay(
                                Circle()
                                    .stroke(.white, lineWidth: courseColor == color ? 2 : 0)
                            )
                            .onTapGesture {
                                courseColor = color
                                HapticService.selection()
                            }
                    }
                }
            }
            .padding(Theme.spacing)
            .cardStyle()

            Spacer()

            VStack(spacing: Theme.smallSpacing) {
                Button(action: finishOnboarding) {
                    Text(courseName.isEmpty ? "Skip & Get Started" : "Add Course & Get Started")
                        .font(Theme.headlineFont)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Theme.accent)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius))
                }
                .accessibilityLabel(courseName.isEmpty ? "Skip and get started" : "Add course and get started")
            }
        }
        .padding(Theme.spacing * 2)
    }

    private func nextButton(action: @escaping () -> Void) -> some View {
        Button(action: {
            HapticService.light()
            action()
        }) {
            Text("Continue")
                .font(Theme.headlineFont)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Theme.accent)
                .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius))
        }
        .accessibilityLabel("Continue")
    }

    private func saveSchedule() {
        let wakeComponents = Calendar.current.dateComponents([.hour, .minute], from: wakeTime)
        let sleepComponents = Calendar.current.dateComponents([.hour, .minute], from: sleepTime)

        UserDefaults.standard.set(wakeComponents.hour ?? 7, forKey: AppConstants.wakeTimeHourKey)
        UserDefaults.standard.set(wakeComponents.minute ?? 0, forKey: AppConstants.wakeTimeMinuteKey)
        UserDefaults.standard.set(sleepComponents.hour ?? 23, forKey: AppConstants.sleepTimeHourKey)
        UserDefaults.standard.set(sleepComponents.minute ?? 0, forKey: AppConstants.sleepTimeMinuteKey)
    }

    private func finishOnboarding() {
        if !courseName.trimmingCharacters(in: .whitespaces).isEmpty {
            let course = Course(
                name: courseName.trimmingCharacters(in: .whitespaces),
                color: courseColor
            )
            context.insert(course)
            try? context.save()
        }

        onboardingCompleted = true
        HapticService.success()
        isPresented = false
    }
}
