import SwiftUI

struct DailyBriefingCard: View {
    let lectureCount: Int
    let studyBlockCount: Int
    let gymCount: Int
    let deadlineCount: Int
    let urgentAssignment: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.smallSpacing) {
            HStack {
                Text("Today's Plan")
                    .font(Theme.headlineFont)
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Text(Date().shortDateString)
                    .font(Theme.captionFont)
                    .foregroundStyle(Theme.textSecondary)
            }

            HStack(spacing: Theme.spacing) {
                briefingItem(count: lectureCount, label: "Lectures", icon: "book.fill", color: Theme.accent)
                briefingItem(count: studyBlockCount, label: "Study", icon: "brain.head.profile", color: Color(hex: "#8B5CF6"))
                briefingItem(count: gymCount, label: "Gym", icon: "dumbbell.fill", color: Theme.gym)
                if deadlineCount > 0 {
                    briefingItem(count: deadlineCount, label: "Due", icon: "exclamationmark.circle.fill", color: Theme.danger)
                }
            }

            if let urgent = urgentAssignment {
                HStack(spacing: Theme.tinySpacing) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(Theme.warning)
                        .font(.caption)
                    Text("\(urgent) due tomorrow!")
                        .font(Theme.captionFont)
                        .foregroundStyle(Theme.warning)
                }
            }
        }
        .padding(Theme.spacing)
        .cardStyle()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Daily briefing: \(lectureCount) lectures, \(studyBlockCount) study blocks, \(gymCount) gym sessions")
    }

    private func briefingItem(count: Int, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(color)
            Text("\(count)")
                .font(.system(.title3, design: .rounded, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}
