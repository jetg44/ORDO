import Foundation
import SwiftUI

enum Priority: String, Codable, CaseIterable, Comparable {
    case low, medium, high, critical

    var sortOrder: Int {
        switch self {
        case .low: return 0
        case .medium: return 1
        case .high: return 2
        case .critical: return 3
        }
    }

    static func < (lhs: Priority, rhs: Priority) -> Bool {
        lhs.sortOrder < rhs.sortOrder
    }

    var label: String {
        rawValue.capitalized
    }

    var color: Color {
        switch self {
        case .low: return .secondary
        case .medium: return Color(hex: "#F59E0B")
        case .high: return Color(hex: "#EF4444")
        case .critical: return Color(hex: "#DC2626")
        }
    }
}

enum Status: String, Codable, CaseIterable {
    case notStarted, inProgress, done

    var label: String {
        switch self {
        case .notStarted: return "To Do"
        case .inProgress: return "In Progress"
        case .done: return "Done"
        }
    }
}

enum FileType: String, Codable, CaseIterable {
    case pdf, docx, image, other

    var iconName: String {
        switch self {
        case .pdf: return "doc.fill"
        case .docx: return "doc.text.fill"
        case .image: return "photo.fill"
        case .other: return "paperclip"
        }
    }
}

enum LifeCategory: String, Codable, CaseIterable {
    case gym, personal, work, social, rest

    var label: String {
        rawValue.capitalized
    }

    var color: Color {
        switch self {
        case .gym: return Color(hex: "#06B6D4")
        case .personal: return Color(.secondaryLabel)
        case .work: return Color(hex: "#6366F1")
        case .social: return Color(hex: "#F59E0B")
        case .rest: return Color(hex: "#10B981")
        }
    }

    var iconName: String {
        switch self {
        case .gym: return "dumbbell.fill"
        case .personal: return "person.fill"
        case .work: return "briefcase.fill"
        case .social: return "person.2.fill"
        case .rest: return "moon.fill"
        }
    }
}

enum Recurrence: Codable, Hashable {
    case daily
    case weekly(days: [Int])
    case custom(interval: Int)

    var label: String {
        switch self {
        case .daily: return "Daily"
        case .weekly(let days):
            let dayNames = days.compactMap { dayNumber -> String? in
                let formatter = DateFormatter()
                formatter.shortWeekdaySymbols = formatter.shortWeekdaySymbols
                guard dayNumber >= 1, dayNumber <= 7 else { return nil }
                return formatter.shortWeekdaySymbols[dayNumber - 1]
            }
            return "Weekly: \(dayNames.joined(separator: ", "))"
        case .custom(let interval):
            return "Every \(interval) days"
        }
    }
}

enum ReminderType: Codable, Hashable {
    case atDeadline
    case daysBefore(Int)
    case custom(Date)

    var label: String {
        switch self {
        case .atDeadline: return "At deadline"
        case .daysBefore(let days): return "\(days) day\(days == 1 ? "" : "s") before"
        case .custom(let date):
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            formatter.timeStyle = .short
            return formatter.string(from: date)
        }
    }
}
