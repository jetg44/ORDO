import SwiftUI
import SwiftData

struct TaskDetailSheet: View {
    @Bindable var assignment: Assignment
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var newSubtaskTitle = ""
    @State private var showingDeleteConfirm = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.spacing) {
                    headerSection
                    Divider()
                    statusSection
                    Divider()
                    subtasksSection
                    Divider()
                    detailsSection

                    if let notes = assignment.notes, !notes.isEmpty {
                        Divider()
                        notesSection(notes)
                    }

                    Spacer(minLength: 40)
                    deleteButton
                }
                .padding(Theme.spacing)
            }
            .background(Theme.background)
            .navigationTitle("Task Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .alert("Delete Assignment?", isPresented: $showingDeleteConfirm) {
                Button("Delete", role: .destructive) {
                    context.delete(assignment)
                    try? context.save()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will permanently delete \"\(assignment.title)\" and all its subtasks.")
            }
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            if let course = assignment.course {
                Text(course.name)
                    .font(Theme.captionFont)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color(hex: course.color))
                    .clipShape(Capsule())
            }

            Text(assignment.title)
                .font(Theme.titleFont)
                .foregroundStyle(Theme.textPrimary)

            HStack(spacing: Theme.spacing) {
                Label(assignment.dueDate.shortDateString, systemImage: "calendar")
                    .font(Theme.captionFont)
                    .foregroundStyle(assignment.isOverdue ? Theme.danger : Theme.textSecondary)

                Label(assignment.priority.label, systemImage: "flag.fill")
                    .font(Theme.captionFont)
                    .foregroundStyle(assignment.priority.color)
            }
        }
    }

    private var statusSection: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            Text("Status")
                .font(Theme.headlineFont)

            HStack(spacing: Theme.smallSpacing) {
                ForEach(Status.allCases, id: \.rawValue) { status in
                    Button(action: {
                        assignment.status = status
                        try? context.save()
                        if status == .done {
                            HapticService.success()
                        } else {
                            HapticService.light()
                        }
                    }) {
                        Text(status.label)
                            .font(Theme.captionFont)
                            .foregroundStyle(assignment.status == status ? .white : Theme.textPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(assignment.status == status ? Theme.accent : Theme.surface)
                            .clipShape(Capsule())
                    }
                    .accessibilityLabel("Set status to \(status.label)")
                }
            }
        }
    }

    private var subtasksSection: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            HStack {
                Text("Subtasks")
                    .font(Theme.headlineFont)
                Spacer()
                if !assignment.subtasks.isEmpty {
                    Text("\(assignment.subtasks.filter(\.isDone).count)/\(assignment.subtasks.count)")
                        .font(Theme.captionFont)
                        .foregroundStyle(Theme.textSecondary)
                }
            }

            ForEach(assignment.subtasks.sorted(by: { !$0.isDone && $1.isDone }), id: \.id) { subtask in
                HStack {
                    Button(action: {
                        subtask.isDone.toggle()
                        try? context.save()
                        HapticService.light()
                    }) {
                        Image(systemName: subtask.isDone ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(subtask.isDone ? Theme.success : Theme.textSecondary)
                    }
                    .accessibilityLabel(subtask.isDone ? "Mark \(subtask.title) incomplete" : "Mark \(subtask.title) complete")

                    Text(subtask.title)
                        .strikethrough(subtask.isDone)
                        .foregroundStyle(subtask.isDone ? Theme.textSecondary : Theme.textPrimary)

                    Spacer()

                    Button(action: {
                        context.delete(subtask)
                        try? context.save()
                    }) {
                        Image(systemName: "xmark")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .accessibilityLabel("Delete subtask \(subtask.title)")
                }
                .padding(.vertical, 2)
            }

            HStack {
                TextField("Add subtask", text: $newSubtaskTitle)
                    .textFieldStyle(.plain)
                    .font(Theme.bodyFont)
                    .onSubmit(addSubtask)

                Button(action: addSubtask) {
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(Theme.accent)
                }
                .disabled(newSubtaskTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                .accessibilityLabel("Add subtask")
            }
            .padding(Theme.smallSpacing)
            .background(Theme.surface)
            .clipShape(RoundedRectangle(cornerRadius: Theme.smallCornerRadius))
        }
    }

    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            Text("Details")
                .font(Theme.headlineFont)

            HStack {
                Text("Estimated time")
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Text("\(assignment.estimatedMinutes) min")
                    .foregroundStyle(Theme.textPrimary)
            }

            HStack {
                Text("Time scheduled")
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Text("\(assignment.minutesAlreadyScheduled) min")
                    .foregroundStyle(Theme.textPrimary)
            }

            HStack {
                Text("Remaining")
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Text("\(assignment.remainingMinutes) min")
                    .foregroundStyle(assignment.remainingMinutes > 0 ? Theme.warning : Theme.success)
            }
        }
    }

    private func notesSection(_ notes: String) -> some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            Text("Notes")
                .font(Theme.headlineFont)
            Text(notes)
                .font(Theme.bodyFont)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    private var deleteButton: some View {
        Button(action: { showingDeleteConfirm = true }) {
            HStack {
                Spacer()
                Label("Delete Assignment", systemImage: "trash")
                    .foregroundStyle(Theme.danger)
                Spacer()
            }
            .padding()
            .background(Theme.danger.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius))
        }
        .accessibilityLabel("Delete assignment")
        .accessibilityHint("Permanently deletes this assignment")
    }

    private func addSubtask() {
        let title = newSubtaskTitle.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { return }
        let subtask = Subtask(title: title, assignment: assignment)
        context.insert(subtask)
        assignment.subtasks.append(subtask)
        try? context.save()
        newSubtaskTitle = ""
        HapticService.light()
    }
}
