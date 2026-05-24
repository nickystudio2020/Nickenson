import Foundation

// MARK: - Task Priority
enum TaskPriority: Int, Codable, CaseIterable {
    case low = 1
    case medium = 2
    case high = 3
    case urgent = 4

    var label: String {
        switch self {
        case .low: return "Low"
        case .medium: return "Medium"
        case .high: return "High"
        case .urgent: return "Urgent"
        }
    }

    var emoji: String {
        switch self {
        case .low: return "🔵"
        case .medium: return "🟡"
        case .high: return "🟠"
        case .urgent: return "🔴"
        }
    }

    var color: String {
        switch self {
        case .low: return "#4A90D9"
        case .medium: return "#F5A623"
        case .high: return "#E8703A"
        case .urgent: return "#D0021B"
        }
    }
}

// MARK: - Task Category
enum TaskCategory: String, Codable, CaseIterable {
    case work = "Work"
    case personal = "Personal"
    case health = "Health"
    case finance = "Finance"
    case social = "Social"
    case learning = "Learning"
    case home = "Home"
    case other = "Other"

    var emoji: String {
        switch self {
        case .work: return "💼"
        case .personal: return "✨"
        case .health: return "💪"
        case .finance: return "💰"
        case .social: return "👥"
        case .learning: return "📚"
        case .home: return "🏠"
        case .other: return "📝"
        }
    }
}

// MARK: - AI Parsed Task
struct AIParsedTask: Codable {
    var title: String
    var category: TaskCategory
    var priority: TaskPriority
    var dueDate: Date?
    var estimatedMinutes: Int
    var aiNote: String
}

// MARK: - Task
struct NickenTask: Identifiable, Codable {
    var id: UUID = UUID()
    var title: String
    var category: TaskCategory
    var priority: TaskPriority
    var dueDate: Date?
    var estimatedMinutes: Int
    var aiNote: String
    var isCompleted: Bool = false
    var completedAt: Date?
    var createdAt: Date = Date()
    var rawInput: String

    var isOverdue: Bool {
        guard let due = dueDate, !isCompleted else { return false }
        return due < Date()
    }

    var isDueToday: Bool {
        guard let due = dueDate else { return false }
        return Calendar.current.isDateInToday(due)
    }

    var isDueTomorrow: Bool {
        guard let due = dueDate else { return false }
        return Calendar.current.isDateInTomorrow(due)
    }

    var dueDateLabel: String {
        guard let due = dueDate else { return "No deadline" }
        if isOverdue { return "⚠️ Overdue" }
        if isDueToday { return "📅 Today" }
        if isDueTomorrow { return "🌅 Tomorrow" }
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        return formatter.string(from: due)
    }
}

// MARK: - Daily AI Briefing
struct DailyBriefing: Codable {
    var date: Date
    var message: String
    var focusTaskIds: [UUID]
    var motivationalTip: String
}

// MARK: - Shared Storage Key
struct AppGroupKeys {
    static let appGroupID = "group.com.nickenstudio.NickenTaskAI"
    static let tasksKey = "nicken_tasks"
    static let briefingKey = "nicken_briefing"
    static let lastSyncKey = "nicken_last_sync"
    static let streakKey = "nicken_streak"
}
