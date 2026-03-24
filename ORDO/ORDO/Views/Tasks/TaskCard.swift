import SwiftUI

struct TaskCard: View {
    let assignment: Assignment
    var onMarkDone: () -> Void = {}
    var onSnooze: () -> Void = {}
    var onTap: () -> Void = {}

    @State private var offset: CGFloat = 0

    var body: some View {
        ZStack {
            HStack {
                swipeLeftBackground
                Spacer()
            }

            HStack {
                Spacer()
                swipeRightBackground
            }

            cardContent
                .offset(x: offset)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            offset = value.translation.width
                        }
                        .onEnded { value in
                            withAnimation(Theme.springAnimation) {
                                if value.translation.width > 100 {
                                    onMarkDone()
                                    offset = 0
                                } else if value.translation.width < -100 {
                                    onSnooze()
                                    offset = 0
                                } else {
                                    offset = 0
                                }
                            }
                        }
                )
        }
        .frame(width: 260)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(assignment.title), \(assignment.priority.label) priority, \(dueText)")
        .accessibilityHint("Tap for details. Swipe right to complete. Swipe left to snooze.")
        .accessibilityAction(named: "Mark Done") { onMarkDone() }
        .accessibilityAction(named: "Snooze") { onSnooze() }
    }

    private var cardContent: some View {
        Button(action: {
            HapticService.light()
            onTap()
        }) {
            VStack(alignment: .leading, spacing: Theme.smallSpacing) {
                HStack {
                    if let course = assignment.course {
                        Text(course.name)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color(hex: course.color))
                            .clipShape(Capsule())
                    }
                    Spacer()
                    Circle()
                        .fill(assignment.priority.color)
                        .frame(width: 8, height: 8)
                }

                Text(assignment.title)
                    .font(Theme.headlineFont)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                HStack {
                    Image(systemName: "clock")
                        .font(.system(size: 10))
                    Text(dueText)
                        .font(Theme.captionFont)
                }
                .foregroundStyle(assignment.isOverdue ? Theme.danger : Theme.textSecondary)

                if !assignment.subtasks.isEmpty {
                    subtaskProgress
                }

                HStack {
                    Image(systemName: "timer")
                        .font(.system(size: 10))
                    Text("\(assignment.estimatedMinutes) min")
                        .font(Theme.captionFont)
                    Spacer()
                }
                .foregroundStyle(Theme.textSecondary)
            }
            .padding(Theme.spacing)
            .cardStyle()
        }
        .buttonStyle(.plain)
    }

    private var subtaskProgress: some View {
        VStack(alignment: .leading, spacing: 2) {
            let done = assignment.subtasks.filter(\.isDone).count
            let total = assignment.subtasks.count
            HStack {
                Text("\(done)/\(total) subtasks")
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Theme.surface)
                        .frame(height: 4)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Theme.accent)
                        .frame(width: geo.size.width * assignment.subtaskProgress, height: 4)
                }
            }
            .frame(height: 4)
        }
    }

    private var swipeRightBackground: some View {
        HStack {
            Spacer()
            VStack {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title2)
                Text("Done")
                    .font(.caption)
            }
            .foregroundStyle(.white)
            .padding()
        }
        .frame(width: 260)
        .background(Theme.success)
        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius))
    }

    private var swipeLeftBackground: some View {
        HStack {
            VStack {
                Image(systemName: "moon.fill")
                    .font(.title2)
                Text("Snooze")
                    .font(.caption)
            }
            .foregroundStyle(.white)
            .padding()
            Spacer()
        }
        .frame(width: 260)
        .background(Theme.warning)
        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius))
    }

    private var dueText: String {
        let days = assignment.daysUntilDue
        if days < 0 { return "\(abs(days)) days overdue" }
        if days == 0 { return "Due today" }
        if days == 1 { return "Due tomorrow" }
        return "\(days) days left"
    }
}
