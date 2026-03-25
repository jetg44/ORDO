import SwiftUI
import SwiftData

struct CourseDetailView: View {
    @Bindable var course: Course
    @Environment(\.modelContext) private var context
    @Query private var studySessions: [StudySession]

    @State private var viewModel = CourseViewModel()
    @State private var showingAddAssignment = false
    @State private var showingUploadMaterial = false
    @State private var showingEditCourse = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.spacing) {
                headerCard
                statsRow
                assignmentsSection
                materialsSection
            }
            .padding(Theme.spacing)
        }
        .background(Theme.background)
        .navigationTitle(course.name)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button(action: { showingAddAssignment = true }) {
                        Label("Add Assignment", systemImage: "plus.circle")
                    }
                    Button(action: { showingUploadMaterial = true }) {
                        Label("Upload Material", systemImage: "doc.badge.plus")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showingAddAssignment) {
            AddAssignmentSheet(course: course)
        }
        .sheet(isPresented: $showingUploadMaterial) {
            DocumentIngestionSheet(preselectedCourse: course)
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            HStack {
                Circle()
                    .fill(Color(hex: course.color))
                    .frame(width: 16, height: 16)
                if let professor = course.professor {
                    Text(professor)
                        .font(Theme.bodyFont)
                        .foregroundStyle(Theme.textSecondary)
                }
            }

            if !course.weeklySlots.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(course.weeklySlots.sorted(by: { $0.dayOfWeek < $1.dayOfWeek }), id: \.id) { slot in
                        HStack(spacing: 6) {
                            Text(dayName(slot.dayOfWeek))
                                .font(.system(size: 12, weight: .medium))
                                .frame(width: 40, alignment: .leading)
                            Text("\(slot.startTime.timeString) — \(slot.endTime.timeString)")
                                .font(.system(size: 12, design: .monospaced))
                            if let location = slot.location {
                                Text(location)
                                    .font(.system(size: 12))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                    }
                }
                .foregroundStyle(Theme.textSecondary)
            }
        }
        .padding(Theme.spacing)
        .cardStyle()
    }

    private var statsRow: some View {
        HStack(spacing: Theme.spacing) {
            statCard(
                value: "\(course.assignments.count)",
                label: "Assignments",
                icon: "doc.text"
            )
            statCard(
                value: String(format: "%.1fh", viewModel.totalStudyHours(for: course, sessions: studySessions)),
                label: "Study Time",
                icon: "clock"
            )
            statCard(
                value: "\(course.materials.count)",
                label: "Materials",
                icon: "paperclip"
            )
        }
    }

    private func statCard(value: String, label: String, icon: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(Color(hex: course.color))
            Text(value)
                .font(.system(.title3, design: .rounded, weight: .bold))
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Theme.spacing)
        .cardStyle()
    }

    private var assignmentsSection: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            HStack {
                Text("Assignments")
                    .font(Theme.headlineFont)
                Spacer()
                Button(action: { showingAddAssignment = true }) {
                    Image(systemName: "plus")
                        .foregroundStyle(Theme.accent)
                }
                .accessibilityLabel("Add assignment")
            }

            let overdue = viewModel.overdueAssignments(for: course)
            let upcoming = viewModel.upcomingAssignments(for: course)
            let completed = viewModel.completedAssignments(for: course)

            if overdue.isEmpty && upcoming.isEmpty && completed.isEmpty {
                EmptyStateView(icon: "doc.text", title: "No assignments yet", subtitle: "Add your first assignment")
            }

            if !overdue.isEmpty {
                Text("Overdue")
                    .font(Theme.captionFont)
                    .foregroundStyle(Theme.danger)
                ForEach(overdue, id: \.id) { assignment in
                    assignmentRow(assignment, isOverdue: true)
                }
            }

            if !upcoming.isEmpty {
                Text("Upcoming")
                    .font(Theme.captionFont)
                    .foregroundStyle(Theme.textSecondary)
                ForEach(upcoming, id: \.id) { assignment in
                    assignmentRow(assignment, isOverdue: false)
                }
            }

            if !completed.isEmpty {
                Text("Completed")
                    .font(Theme.captionFont)
                    .foregroundStyle(Theme.success)
                ForEach(completed.prefix(5), id: \.id) { assignment in
                    assignmentRow(assignment, isOverdue: false)
                }
            }
        }
    }

    private func assignmentRow(_ assignment: Assignment, isOverdue: Bool) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(assignment.title)
                    .font(Theme.bodyFont)
                    .foregroundStyle(Theme.textPrimary)
                    .strikethrough(assignment.status == .done)
                Text(assignment.dueDate.shortDateString)
                    .font(Theme.captionFont)
                    .foregroundStyle(isOverdue ? Theme.danger : Theme.textSecondary)
            }
            Spacer()
            Circle()
                .fill(assignment.priority.color)
                .frame(width: 8, height: 8)
            Text(assignment.status.label)
                .font(.system(size: 10))
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(Theme.smallSpacing)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.smallCornerRadius))
    }

    private var materialsSection: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            HStack {
                Text("Materials")
                    .font(Theme.headlineFont)
                Spacer()
                Button(action: { showingUploadMaterial = true }) {
                    Image(systemName: "plus")
                        .foregroundStyle(Theme.accent)
                }
                .accessibilityLabel("Upload material")
            }

            if course.materials.isEmpty {
                EmptyStateView(icon: "paperclip", title: "No materials", subtitle: "Upload PDFs, docs, or images")
            } else {
                ForEach(course.materials.sorted(by: { $0.uploadDate > $1.uploadDate }), id: \.id) { material in
                    HStack {
                        Image(systemName: material.fileType.iconName)
                            .foregroundStyle(Color(hex: course.color))
                        VStack(alignment: .leading) {
                            Text(material.fileName)
                                .font(Theme.bodyFont)
                                .lineLimit(1)
                            Text(material.uploadDate.shortDateString)
                                .font(Theme.captionFont)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer()
                        if !material.extractedDates.isEmpty {
                            Text("\(material.extractedDates.count) dates")
                                .font(.system(size: 10))
                                .foregroundStyle(Theme.accent)
                        }
                    }
                    .padding(Theme.smallSpacing)
                    .background(Theme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.smallCornerRadius))
                }
            }
        }
    }

    private func dayName(_ day: Int) -> String {
        let names = ["", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        return day >= 1 && day <= 7 ? names[day] : ""
    }
}

struct AddAssignmentSheet: View {
    let course: Course
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var dueDate = Date().adding(days: 7)
    @State private var estimatedMinutes = 60
    @State private var priority: Priority = .medium
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Assignment Info") {
                    TextField("Title", text: $title)
                    DatePicker("Due Date", selection: $dueDate, displayedComponents: [.date, .hourAndMinute])
                }

                Section("Effort") {
                    Stepper("Estimated: \(estimatedMinutes) min", value: $estimatedMinutes, in: 15...480, step: 15)
                    Picker("Priority", selection: $priority) {
                        ForEach(Priority.allCases, id: \.rawValue) { p in
                            Text(p.label).tag(p)
                        }
                    }
                }

                Section("Notes") {
                    TextField("Optional notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle("Add Assignment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") { save() }
                        .fontWeight(.semibold)
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func save() {
        let assignment = Assignment(
            title: title.trimmingCharacters(in: .whitespaces),
            course: course,
            dueDate: dueDate,
            estimatedMinutes: estimatedMinutes,
            priority: priority,
            notes: notes.nilIfEmpty
        )
        context.insert(assignment)
        course.assignments.append(assignment)

        let reminder = ReminderConfig(type: .daysBefore(1), assignment: assignment)
        context.insert(reminder)
        assignment.reminders.append(reminder)

        try? context.save()
        HapticService.success()
        dismiss()
    }
}
