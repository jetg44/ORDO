import SwiftUI
import SwiftData

struct CourseListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Course.name) private var courses: [Course]

    @State private var showingAddCourse = false
    @State private var showingQuickAdd = false

    var body: some View {
        NavigationStack {
            Group {
                if courses.isEmpty {
                    VStack {
                        Spacer()
                        EmptyStateView(
                            icon: "book.closed",
                            title: "No courses yet",
                            subtitle: "Add your first course to get started"
                        )
                        Spacer()
                    }
                } else {
                    ScrollView {
                        LazyVStack(spacing: Theme.smallSpacing) {
                            ForEach(courses, id: \.id) { course in
                                NavigationLink(destination: CourseDetailView(course: course)) {
                                    courseRow(course)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(Theme.spacing)
                    }
                }
            }
            .background(Theme.background)
            .navigationTitle("Courses")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: { showingAddCourse = true }) {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add course")
                    .accessibilityHint("Opens form to add a new course")
                }
            }
            .overlay(alignment: .bottomTrailing) {
                FloatingAddButton { showingQuickAdd = true }
                    .padding(Theme.spacing)
            }
            .sheet(isPresented: $showingAddCourse) {
                AddCourseSheet()
            }
            .sheet(isPresented: $showingQuickAdd) {
                QuickAddSheet()
            }
        }
    }

    private func courseRow(_ course: Course) -> some View {
        HStack(spacing: Theme.spacing) {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(hex: course.color))
                .frame(width: 4, height: 48)

            VStack(alignment: .leading, spacing: 4) {
                Text(course.name)
                    .font(Theme.headlineFont)
                    .foregroundStyle(Theme.textPrimary)

                HStack(spacing: Theme.smallSpacing) {
                    if let professor = course.professor {
                        Label(professor, systemImage: "person")
                            .font(Theme.captionFont)
                            .foregroundStyle(Theme.textSecondary)
                    }

                    let pending = course.assignments.filter { $0.status != .done }.count
                    if pending > 0 {
                        Text("\(pending) pending")
                            .font(Theme.captionFont)
                            .foregroundStyle(Theme.warning)
                    }

                    let overdue = course.assignments.filter { $0.isOverdue }.count
                    if overdue > 0 {
                        Text("\(overdue) overdue")
                            .font(Theme.captionFont)
                            .foregroundStyle(Theme.danger)
                    }
                }
            }

            Spacer()

            if !course.weeklySlots.isEmpty {
                Text("\(course.weeklySlots.count) slots/wk")
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.textSecondary)
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(Theme.spacing)
        .cardStyle()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(course.name), \(course.professor ?? "no professor")")
    }
}
