import SwiftUI
import SwiftData

struct KanbanBoard: View {
    @Environment(\.modelContext) private var context
    @Query private var assignments: [Assignment]
    @Query private var courses: [Course]

    @State private var viewModel = TaskViewModel()
    @State private var selectedAssignment: Assignment?
    @State private var showingDetail = false
    @State private var showingQuickAdd = false
    @State private var showingFilters = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                filterBar
                    .padding(.horizontal, Theme.spacing)
                    .padding(.vertical, Theme.smallSpacing)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: Theme.spacing) {
                        kanbanColumn(title: "To Do", assignments: viewModel.todoAssignments(from: assignments), status: .notStarted)
                        kanbanColumn(title: "In Progress", assignments: viewModel.inProgressAssignments(from: assignments), status: .inProgress)
                        kanbanColumn(title: "Done", assignments: viewModel.doneAssignments(from: assignments), status: .done)
                    }
                    .padding(Theme.spacing)
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.viewAligned)
            }
            .background(Theme.background)
            .navigationTitle("Tasks")
            .navigationBarTitleDisplayMode(.large)
            .overlay(alignment: .bottomTrailing) {
                FloatingAddButton { showingQuickAdd = true }
                    .padding(Theme.spacing)
            }
            .sheet(isPresented: $showingDetail) {
                if let assignment = selectedAssignment {
                    TaskDetailSheet(assignment: assignment)
                }
            }
            .sheet(isPresented: $showingQuickAdd) {
                QuickAddSheet()
            }
            .sheet(isPresented: $showingFilters) {
                filterSheet
            }
            .searchable(text: $viewModel.searchText, prompt: "Search tasks")
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.smallSpacing) {
                Button(action: { showingFilters = true }) {
                    Label("Filters", systemImage: "line.3.horizontal.decrease.circle")
                        .font(Theme.captionFont)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Theme.surface)
                        .clipShape(Capsule())
                }
                .accessibilityLabel("Open filters")

                ForEach(TaskViewModel.SortMode.allCases, id: \.rawValue) { mode in
                    Button(action: {
                        viewModel.sortMode = mode
                        HapticService.selection()
                    }) {
                        Text(mode.rawValue)
                            .font(Theme.captionFont)
                            .foregroundStyle(viewModel.sortMode == mode ? .white : Theme.textPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(viewModel.sortMode == mode ? Theme.accent : Theme.surface)
                            .clipShape(Capsule())
                    }
                    .accessibilityLabel("Sort by \(mode.rawValue)")
                }
            }
        }
    }

    private func kanbanColumn(title: String, assignments: [Assignment], status: Status) -> some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            HStack {
                Text(title)
                    .font(Theme.headlineFont)
                    .foregroundStyle(Theme.textPrimary)
                Text("\(assignments.count)")
                    .font(Theme.captionFont)
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Theme.surface)
                    .clipShape(Capsule())
            }
            .padding(.bottom, Theme.tinySpacing)

            if assignments.isEmpty {
                EmptyStateView(
                    icon: status == .done ? "checkmark.circle" : "tray",
                    title: status == .done ? "No completed tasks" : "No tasks here",
                    subtitle: status == .notStarted ? "Add a task to get started" : nil
                )
                .frame(width: 260)
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: Theme.smallSpacing) {
                        ForEach(assignments, id: \.id) { assignment in
                            TaskCard(
                                assignment: assignment,
                                onMarkDone: { viewModel.markDone(assignment); try? context.save() },
                                onSnooze: { viewModel.snooze(assignment); try? context.save() },
                                onTap: {
                                    selectedAssignment = assignment
                                    showingDetail = true
                                }
                            )
                        }
                    }
                }
            }
        }
        .frame(width: 276)
    }

    private var filterSheet: some View {
        NavigationStack {
            List {
                Section("Course") {
                    Button("All Courses") {
                        viewModel.filterCourse = nil
                        HapticService.selection()
                    }
                    .foregroundStyle(viewModel.filterCourse == nil ? Theme.accent : Theme.textPrimary)

                    ForEach(courses, id: \.id) { course in
                        Button(action: {
                            viewModel.filterCourse = course
                            HapticService.selection()
                        }) {
                            HStack {
                                Circle()
                                    .fill(Color(hex: course.color))
                                    .frame(width: 12, height: 12)
                                Text(course.name)
                                    .foregroundStyle(viewModel.filterCourse?.id == course.id ? Theme.accent : Theme.textPrimary)
                            }
                        }
                    }
                }

                Section("Priority") {
                    Button("All Priorities") {
                        viewModel.filterPriority = nil
                        HapticService.selection()
                    }
                    .foregroundStyle(viewModel.filterPriority == nil ? Theme.accent : Theme.textPrimary)

                    ForEach(Priority.allCases, id: \.rawValue) { priority in
                        Button(action: {
                            viewModel.filterPriority = priority
                            HapticService.selection()
                        }) {
                            HStack {
                                Circle()
                                    .fill(priority.color)
                                    .frame(width: 12, height: 12)
                                Text(priority.label)
                                    .foregroundStyle(viewModel.filterPriority == priority ? Theme.accent : Theme.textPrimary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { showingFilters = false }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
