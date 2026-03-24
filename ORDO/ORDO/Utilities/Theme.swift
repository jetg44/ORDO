import SwiftUI

enum Theme {
    static let background = Color(.systemBackground)
    static let surface = Color(.secondarySystemBackground)
    static let textPrimary = Color(.label)
    static let textSecondary = Color(.secondaryLabel)
    static let accent = Color(hex: "#6366F1")
    static let success = Color(hex: "#10B981")
    static let warning = Color(hex: "#F59E0B")
    static let danger = Color(hex: "#EF4444")
    static let gym = Color(hex: "#06B6D4")

    static let coursePalette: [String] = [
        "#6366F1", "#8B5CF6", "#EC4899", "#EF4444",
        "#F59E0B", "#10B981", "#06B6D4", "#3B82F6",
        "#14B8A6", "#F97316", "#84CC16", "#A855F7"
    ]

    static let cardShadow: CGFloat = 0.5
    static let cardShadowOpacity: CGFloat = 0.08
    static let cornerRadius: CGFloat = 12
    static let smallCornerRadius: CGFloat = 8
    static let spacing: CGFloat = 16
    static let smallSpacing: CGFloat = 8
    static let tinySpacing: CGFloat = 4

    static let springAnimation = Animation.spring(response: 0.35, dampingFraction: 0.8)

    static let titleFont = Font.system(.title2, design: .default, weight: .bold)
    static let headlineFont = Font.system(.headline, design: .default, weight: .semibold)
    static let bodyFont = Font.system(.body, design: .default)
    static let captionFont = Font.system(.caption, design: .default)
    static let largeTitleFont = Font.system(.largeTitle, design: .default, weight: .bold)
}
