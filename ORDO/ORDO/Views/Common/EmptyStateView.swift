import SwiftUI

struct EmptyStateView: View {
    let icon: String
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(spacing: Theme.smallSpacing) {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundStyle(Theme.textSecondary.opacity(0.5))

            Text(title)
                .font(Theme.bodyFont)
                .foregroundStyle(Theme.textSecondary)

            if let subtitle = subtitle {
                Text(subtitle)
                    .font(Theme.captionFont)
                    .foregroundStyle(Theme.textSecondary.opacity(0.7))
            }
        }
        .padding(Theme.spacing)
        .accessibilityElement(children: .combine)
    }
}
