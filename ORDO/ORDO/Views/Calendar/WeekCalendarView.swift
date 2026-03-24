import SwiftUI
import SwiftData

struct WeekCalendarView: View {
    @Environment(\.modelContext) private var context
    @Query private var courses: [Course]
    @Query private var weeklySlots: [WeeklySlot]
    @Query private var studySessions: [StudySession]
    @Query private var lifeBlocks: [LifeBlock]
    @Query private var assignments: [Assignment]

    @State private var viewModel = CalendarViewModel()
    @State private var selectedBlock: BlockType?
    @State private var showingBlockDetail = false
    @State private var showingQuickAdd = false
    @State private var dragOffset: CGFloat = 0
    @State private var magnification: CGFloat = 1.0

    private let baseHourHeight: CGFloat = 60
    private let timeColumnWidth: CGFloat = 44

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if Date().isSameDay(as: viewModel.selectedDate) {
                    dailyBriefing
                        .padding(.horizontal, Theme.spacing)
                        .padding(.top, Theme.smallSpacing)
                }

                weekHeader
                    .padding(.horizontal, Theme.spacing)
                    .padding(.vertical, Theme.smallSpacing)

                Divider()

                timeGrid
            }
            .background(Theme.background)
            .navigationTitle(viewModel.currentWeekStart.monthYearString)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: { viewModel.previousWeek() }) {
                        Image(systemName: "chevron.left")
                    }
                    .accessibilityLabel("Previous week")
                    .accessibilityHint("Navigate to previous week")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: { viewModel.nextWeek() }) {
                        Image(systemName: "chevron.right")
                    }
                    .accessibilityLabel("Next week")
                    .accessibilityHint("Navigate to next week")
                }
            }
            .overlay(alignment: .bottomTrailing) {
                VStack(spacing: 12) {
                    todayButton
                    FloatingAddButton { showingQuickAdd = true }
                }
                .padding(Theme.spacing)
            }
            .sheet(isPresented: $showingBlockDetail) {
                if let block = selectedBlock {
                    BlockDetailSheet(blockType: block)
                        .presentationDetents([.medium])
                }
            }
            .sheet(isPresented: $showingQuickAdd) {
                QuickAddSheet()
            }
            .gesture(
                MagnificationGesture()
                    .onChanged { value in
                        magnification = value
                    }
                    .onEnded { value in
                        viewModel.adjustZoom(viewModel.zoomScale * value)
                        magnification = 1.0
                    }
            )
        }
    }

    private var dailyBriefing: some View {
        let today = Date()
        let todayLectures = viewModel.lecturesForDay(today, slots: weeklySlots).count
        let todaySessions = viewModel.sessionsForDay(today, sessions: studySessions).count
        let todayGym = viewModel.lifeBlocksForDay(today, blocks: lifeBlocks).filter { $0.category == .gym }.count
        let todayDeadlines = viewModel.deadlinesForDay(today, assignments: assignments).count
        let tomorrowDeadlines = viewModel.deadlinesForDay(today.adding(days: 1), assignments: assignments)
        let urgent = tomorrowDeadlines.first?.title

        return DailyBriefingCard(
            lectureCount: todayLectures,
            studyBlockCount: todaySessions,
            gymCount: todayGym,
            deadlineCount: todayDeadlines,
            urgentAssignment: urgent
        )
    }

    private var weekHeader: some View {
        HStack(spacing: 0) {
            Spacer().frame(width: timeColumnWidth)
            ForEach(viewModel.weekDates, id: \.self) { date in
                VStack(spacing: 2) {
                    Text(date.shortDayName)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                    Text(date.dayNumber)
                        .font(.system(size: 14, weight: date.isSameDay(as: Date()) ? .bold : .regular))
                        .foregroundStyle(date.isSameDay(as: Date()) ? .white : Theme.textPrimary)
                        .frame(width: 28, height: 28)
                        .background(date.isSameDay(as: Date()) ? Theme.accent : Color.clear)
                        .clipShape(Circle())
                }
                .frame(maxWidth: .infinity)
                .onTapGesture {
                    viewModel.selectedDate = date
                    HapticService.selection()
                }
            }
        }
    }

    private var timeGrid: some View {
        ScrollView(.vertical, showsIndicators: false) {
            HStack(alignment: .top, spacing: 0) {
                timeLabels

                ForEach(viewModel.weekDates, id: \.self) { date in
                    let lectures = viewModel.lecturesForDay(date, slots: weeklySlots)
                    let sessions = viewModel.sessionsForDay(date, sessions: studySessions)
                    let blocks = viewModel.lifeBlocksForDay(date, blocks: lifeBlocks)
                    let deadlines = viewModel.deadlinesForDay(date, assignments: assignments)

                    DayColumnView(
                        date: date,
                        lectures: lectures,
                        sessions: sessions,
                        lifeBlocks: blocks,
                        deadlines: deadlines,
                        courses: courses,
                        hourRange: viewModel.visibleHourRange,
                        hourHeight: viewModel.hourHeight(for: baseHourHeight) * magnification,
                        onBlockTap: { blockType in
                            selectedBlock = blockType
                            showingBlockDetail = true
                        }
                    )
                    .frame(maxWidth: .infinity)

                    if date != viewModel.weekDates.last {
                        Divider()
                    }
                }
            }
            .frame(height: CGFloat(viewModel.visibleHourRange.count) * viewModel.hourHeight(for: baseHourHeight) * magnification)
        }
    }

    private var timeLabels: some View {
        VStack(alignment: .trailing, spacing: 0) {
            ForEach(Array(viewModel.visibleHourRange), id: \.self) { hour in
                Text(String(format: "%02d:00", hour))
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(height: viewModel.hourHeight(for: baseHourHeight) * magnification, alignment: .top)
            }
        }
        .frame(width: timeColumnWidth)
        .padding(.trailing, 4)
    }

    private var todayButton: some View {
        Button(action: {
            withAnimation(Theme.springAnimation) {
                viewModel.goToToday()
            }
            HapticService.light()
        }) {
            Image(systemName: "calendar.circle.fill")
                .font(.system(size: 44))
                .foregroundStyle(Theme.accent)
                .background(Circle().fill(Theme.background).padding(4))
                .shadow(color: .black.opacity(0.15), radius: 4, y: 2)
        }
        .accessibilityLabel("Go to today")
        .accessibilityHint("Scrolls calendar to current day")
    }
}

struct BlockDetailSheet: View {
    let blockType: BlockType
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: Theme.spacing) {
                switch blockType {
                case .lecture(let slot, let course):
                    Label(course.name, systemImage: "book.fill")
                        .font(Theme.titleFont)
                        .foregroundStyle(Color(hex: course.color))
                    if let location = slot.location {
                        Label(location, systemImage: "mappin")
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Label("\(slot.startTime.timeString) — \(slot.endTime.timeString)", systemImage: "clock")
                        .foregroundStyle(Theme.textSecondary)
                    if let professor = course.professor {
                        Label(professor, systemImage: "person")
                            .foregroundStyle(Theme.textSecondary)
                    }

                case .studySession(let session):
                    Label("Study Session", systemImage: "brain.head.profile")
                        .font(Theme.titleFont)
                    Text(session.assignment?.title ?? "Study")
                        .font(Theme.headlineFont)
                    if let course = session.assignment?.course {
                        Label(course.name, systemImage: "book.fill")
                            .foregroundStyle(Color(hex: course.color))
                    }
                    Label("\(session.scheduledStart.timeString) — \(session.scheduledEnd.timeString)", systemImage: "clock")
                        .foregroundStyle(Theme.textSecondary)
                    Text("\(session.durationMinutes) minutes")
                        .foregroundStyle(Theme.textSecondary)

                case .lifeBlock(let block):
                    Label(block.title, systemImage: block.category.iconName)
                        .font(Theme.titleFont)
                        .foregroundStyle(block.category.color)
                    Label("\(block.startTime.timeString) — \(block.endTime.timeString)", systemImage: "clock")
                        .foregroundStyle(Theme.textSecondary)
                    if let notes = block.notes {
                        Text(notes)
                            .foregroundStyle(Theme.textSecondary)
                    }

                case .deadline(let assignment):
                    Label(assignment.title, systemImage: "exclamationmark.circle.fill")
                        .font(Theme.titleFont)
                        .foregroundStyle(Theme.danger)
                    if let course = assignment.course {
                        Label(course.name, systemImage: "book.fill")
                            .foregroundStyle(Color(hex: course.color))
                    }
                    Label("Due: \(assignment.dueDate.shortDateString)", systemImage: "calendar")
                        .foregroundStyle(Theme.textSecondary)
                    HStack {
                        Text("Priority:")
                        Text(assignment.priority.label)
                            .foregroundStyle(assignment.priority.color)
                    }
                }

                Spacer()
            }
            .padding(Theme.spacing)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
