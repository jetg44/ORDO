import SwiftUI

enum BlockType {
    case lecture(WeeklySlot, Course)
    case studySession(StudySession)
    case lifeBlock(LifeBlock)
    case deadline(Assignment)
}

struct TimeBlockView: View {
    let blockType: BlockType
    let height: CGFloat
    var onTap: () -> Void = {}

    var body: some View {
        Button(action: {
            HapticService.light()
            onTap()
        }) {
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: max(height, 24))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(backgroundColor)
                .clipShape(RoundedRectangle(cornerRadius: Theme.smallCornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.smallCornerRadius, style: .continuous)
                        .stroke(borderColor, lineWidth: 0.5)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityText)
        .accessibilityHint("Tap to view details")
    }

    @ViewBuilder
    private var content: some View {
        switch blockType {
        case .lecture(let slot, let course):
            VStack(alignment: .leading, spacing: 1) {
                Text(course.name)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                if let location = slot.location, height > 36 {
                    Text(location)
                        .font(.system(size: 9))
                        .foregroundStyle(.white.opacity(0.8))
                        .lineLimit(1)
                }
            }

        case .studySession(let session):
            VStack(alignment: .leading, spacing: 1) {
                Text("Study")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.white.opacity(0.8))
                Text(session.assignment?.title ?? "Study")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }

        case .lifeBlock(let block):
            HStack(spacing: 4) {
                Image(systemName: block.category.iconName)
                    .font(.system(size: 10))
                    .foregroundStyle(.white)
                Text(block.title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }

        case .deadline(let assignment):
            HStack(spacing: 4) {
                Image(systemName: "mappin.circle.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(.white)
                Text(assignment.title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }
        }
    }

    private var backgroundColor: Color {
        switch blockType {
        case .lecture(_, let course):
            return Color(hex: course.color)
        case .studySession(let session):
            if let color = session.assignment?.course?.color {
                return Color(hex: color).lighter()
            }
            return Theme.accent.lighter()
        case .lifeBlock(let block):
            return block.category.color
        case .deadline:
            return Theme.danger
        }
    }

    private var borderColor: Color {
        backgroundColor.opacity(0.3)
    }

    private var accessibilityText: String {
        switch blockType {
        case .lecture(let slot, let course):
            return "Lecture: \(course.name) at \(slot.location ?? "no location")"
        case .studySession(let session):
            return "Study session: \(session.assignment?.title ?? "Study")"
        case .lifeBlock(let block):
            return "\(block.category.label): \(block.title)"
        case .deadline(let assignment):
            return "Deadline: \(assignment.title)"
        }
    }
}
