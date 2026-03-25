import SwiftUI
import SwiftData
import Charts

struct AnalyticsDashboard: View {
    @Query private var studySessions: [StudySession]
    @Query private var assignments: [Assignment]
    @Query private var courses: [Course]
    @Query private var lifeBlocks: [LifeBlock]

    @State private var viewModel = AnalyticsViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.spacing) {
                    timeRangePicker
                    summaryCards
                    studyHoursChart
                    completionRingChart
                    heatmapView
                    gymStreakCard
                }
                .padding(Theme.spacing)
            }
            .background(Theme.background)
            .navigationTitle("Analytics")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var timeRangePicker: some View {
        Picker("Time Range", selection: $viewModel.timeRange) {
            ForEach(AnalyticsViewModel.TimeRange.allCases, id: \.rawValue) { range in
                Text(range.rawValue).tag(range)
            }
        }
        .pickerStyle(.segmented)
    }

    private var summaryCards: some View {
        HStack(spacing: Theme.smallSpacing) {
            summaryCard(
                value: String(format: "%.1f", viewModel.totalStudyHours(sessions: studySessions)),
                unit: "hrs",
                label: "Study Time",
                color: Theme.accent
            )
            let completion = viewModel.completionData(assignments: assignments)
            summaryCard(
                value: "\(completion.completed)",
                unit: "done",
                label: "Completed",
                color: Theme.success
            )
            summaryCard(
                value: viewModel.mostProductiveDay(sessions: studySessions) ?? "—",
                unit: "",
                label: "Best Day",
                color: Theme.warning
            )
        }
    }

    private func summaryCard(value: String, unit: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            HStack(alignment: .lastTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .foregroundStyle(color)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Theme.spacing)
        .cardStyle()
    }

    private var studyHoursChart: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            Text("Study Hours by Course")
                .font(Theme.headlineFont)

            let data = viewModel.studyHoursByCourse(sessions: studySessions, courses: courses)

            if data.isEmpty {
                EmptyStateView(icon: "chart.bar", title: "No study data", subtitle: "Complete study sessions to see stats")
                    .frame(height: 200)
            } else {
                Chart(data) { item in
                    BarMark(
                        x: .value("Course", item.courseName),
                        y: .value("Hours", item.hours)
                    )
                    .foregroundStyle(Color(hex: item.courseColor))
                    .cornerRadius(4)
                }
                .frame(height: 200)
                .chartXAxis {
                    AxisMarks(values: .automatic) { _ in
                        AxisValueLabel()
                            .font(.system(size: 9))
                    }
                }
                .accessibilityLabel("Study hours bar chart by course")
            }
        }
        .padding(Theme.spacing)
        .cardStyle()
    }

    private var completionRingChart: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            Text("Assignment Status")
                .font(Theme.headlineFont)

            let completion = viewModel.completionData(assignments: assignments)
            let total = max(completion.completed + completion.overdue + completion.pending, 1)

            HStack(spacing: Theme.spacing) {
                ZStack {
                    Circle()
                        .stroke(Theme.surface, lineWidth: 12)

                    let completedAngle = Double(completion.completed) / Double(total) * 360
                    let overdueAngle = Double(completion.overdue) / Double(total) * 360

                    Circle()
                        .trim(from: 0, to: CGFloat(completion.completed) / CGFloat(total))
                        .stroke(Theme.success, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                        .rotationEffect(.degrees(-90))

                    Circle()
                        .trim(from: CGFloat(completion.completed) / CGFloat(total),
                              to: CGFloat(completion.completed + completion.overdue) / CGFloat(total))
                        .stroke(Theme.danger, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                        .rotationEffect(.degrees(-90))

                    VStack(spacing: 0) {
                        Text("\(completion.completed)")
                            .font(.system(.title2, design: .rounded, weight: .bold))
                        Text("of \(total)")
                            .font(.system(size: 10))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .frame(width: 100, height: 100)
                .accessibilityLabel("Completion ring: \(completion.completed) of \(total) assignments done")

                VStack(alignment: .leading, spacing: Theme.smallSpacing) {
                    legendItem(color: Theme.success, label: "Completed", count: completion.completed)
                    legendItem(color: Theme.danger, label: "Overdue", count: completion.overdue)
                    legendItem(color: Theme.textSecondary, label: "Pending", count: completion.pending)
                }
            }
        }
        .padding(Theme.spacing)
        .cardStyle()
    }

    private func legendItem(color: Color, label: String, count: Int) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label)
                .font(Theme.captionFont)
                .foregroundStyle(Theme.textSecondary)
            Spacer()
            Text("\(count)")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)
        }
    }

    private var heatmapView: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            Text("Productivity Heatmap")
                .font(Theme.headlineFont)

            let entries = viewModel.productivityHeatmap(sessions: studySessions)
            let maxMinutes = entries.map(\.minutes).max() ?? 1

            let dayLabels = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

            VStack(spacing: 2) {
                HStack(spacing: 2) {
                    Text("")
                        .frame(width: 30)
                    ForEach([6, 8, 10, 12, 14, 16, 18, 20, 22], id: \.self) { hour in
                        Text("\(hour)")
                            .font(.system(size: 8))
                            .frame(maxWidth: .infinity)
                    }
                }

                ForEach(1...7, id: \.self) { day in
                    HStack(spacing: 2) {
                        Text(dayLabels[day - 1])
                            .font(.system(size: 9))
                            .frame(width: 30, alignment: .leading)

                        ForEach(entries.filter { $0.dayOfWeek == day }.sorted(by: { $0.hour < $1.hour }), id: \.id) { entry in
                            let intensity = maxMinutes > 0 ? entry.minutes / maxMinutes : 0
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Theme.accent.opacity(max(0.05, intensity)))
                                .frame(height: 16)
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
            .accessibilityLabel("Productivity heatmap showing study intensity by day and hour")
        }
        .padding(Theme.spacing)
        .cardStyle()
    }

    private var gymStreakCard: some View {
        let streak = viewModel.gymStreak(lifeBlocks: lifeBlocks)

        return HStack {
            Image(systemName: "flame.fill")
                .font(.title)
                .foregroundStyle(streak > 0 ? Theme.gym : Theme.textSecondary)
            VStack(alignment: .leading) {
                Text("Gym Streak")
                    .font(Theme.headlineFont)
                Text(streak > 0 ? "\(streak) day\(streak == 1 ? "" : "s") in a row" : "No current streak")
                    .font(Theme.captionFont)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Text("\(streak)")
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .foregroundStyle(streak > 0 ? Theme.gym : Theme.textSecondary)
        }
        .padding(Theme.spacing)
        .cardStyle()
        .accessibilityLabel("Gym streak: \(streak) days")
    }
}
