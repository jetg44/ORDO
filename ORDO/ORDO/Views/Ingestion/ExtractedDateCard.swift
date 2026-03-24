import SwiftUI

struct ExtractedDateCard: View {
    let result: DateExtractionResult
    let courseName: String?
    var onCreateAssignment: (String) -> Void = { _ in }

    @State private var assignmentTitle = ""
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Image(systemName: "calendar.badge.clock")
                            .foregroundStyle(Theme.accent)
                        Text(result.date.shortDateString)
                            .font(Theme.headlineFont)
                    }

                    HStack(spacing: 4) {
                        confidenceBadge
                        if let course = courseName {
                            Text(course)
                                .font(.system(size: 10))
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                }

                Spacer()

                Button(action: {
                    withAnimation(Theme.springAnimation) {
                        isExpanded.toggle()
                    }
                    HapticService.light()
                }) {
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundStyle(Theme.textSecondary)
                }
                .accessibilityLabel(isExpanded ? "Collapse" : "Expand")
            }

            Text(result.snippet)
                .font(Theme.captionFont)
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(isExpanded ? nil : 2)

            if isExpanded {
                VStack(spacing: Theme.smallSpacing) {
                    TextField("Assignment title", text: $assignmentTitle)
                        .textFieldStyle(.plain)
                        .padding(Theme.smallSpacing)
                        .background(Theme.background)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.smallCornerRadius))

                    Button(action: {
                        let title = assignmentTitle.trimmingCharacters(in: .whitespaces)
                        guard !title.isEmpty else { return }
                        onCreateAssignment(title)
                        HapticService.success()
                    }) {
                        Text("Create Assignment")
                            .font(Theme.bodyFont)
                            .fontWeight(.semibold)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Theme.accent)
                            .clipShape(RoundedRectangle(cornerRadius: Theme.smallCornerRadius))
                    }
                    .disabled(assignmentTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                    .accessibilityLabel("Create assignment from detected date")
                }
            }
        }
        .padding(Theme.spacing)
        .cardStyle()
    }

    private var confidenceBadge: some View {
        let confidence = result.confidence
        let color: Color = confidence > 0.8 ? Theme.success : (confidence > 0.5 ? Theme.warning : Theme.textSecondary)
        let label = confidence > 0.8 ? "High" : (confidence > 0.5 ? "Medium" : "Low")

        return Text("\(label) confidence")
            .font(.system(size: 9, weight: .medium))
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.15))
            .clipShape(Capsule())
    }
}
