import WidgetKit
import SwiftUI

// MARK: - Widget Data Entry
struct TodoEntry: TimelineEntry {
    let date: Date
    let tasks: [NickenTask]
    let briefing: DailyBriefing?
    let completionPercentage: Double
    let streak: Int
}

// MARK: - Timeline Provider
struct TodoProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodoEntry {
        TodoEntry(
            date: Date(),
            tasks: sampleTasks,
            briefing: sampleBriefing,
            completionPercentage: 0.4,
            streak: 3
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (TodoEntry) -> Void) {
        completion(entry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodoEntry>) -> Void) {
        let current = entry()
        // Refresh every 30 minutes
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
        let timeline = Timeline(entries: [current], policy: .after(next))
        completion(timeline)
    }

    private func entry() -> TodoEntry {
        let storage = SharedStorage()
        return TodoEntry(
            date: Date(),
            tasks: storage.tasks,
            briefing: storage.briefing,
            completionPercentage: storage.completionPercentage,
            streak: storage.streak
        )
    }
}

// MARK: - Shared Storage (read-only for widget)
struct SharedStorage {
    private var defaults = UserDefaults(suiteName: AppGroupKeys.appGroupID)

    var tasks: [NickenTask] {
        guard let data = defaults?.data(forKey: AppGroupKeys.tasksKey),
              let decoded = try? JSONDecoder().decode([NickenTask].self, from: data)
        else { return [] }
        return decoded
    }

    var briefing: DailyBriefing? {
        guard let data = defaults?.data(forKey: AppGroupKeys.briefingKey),
              let decoded = try? JSONDecoder().decode(DailyBriefing.self, from: data),
              Calendar.current.isDateInToday(decoded.date)
        else { return nil }
        return decoded
    }

    var completionPercentage: Double {
        guard !tasks.isEmpty else { return 0 }
        return Double(tasks.filter { $0.isCompleted }.count) / Double(tasks.count)
    }

    var streak: Int { defaults?.integer(forKey: AppGroupKeys.streakKey) ?? 0 }

    var incompleteTasks: [NickenTask] {
        tasks.filter { !$0.isCompleted }
            .sorted { $0.priority.rawValue > $1.priority.rawValue }
    }
}

// MARK: - Widget Entry Point
struct TodoWidget: Widget {
    let kind: String = "NickenTaskWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TodoProvider()) { entry in
            TodoWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("NickenTask AI")
        .description("Smart to-do list powered by Claude AI")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// MARK: - Sample Data for Previews
let sampleTasks: [NickenTask] = [
    NickenTask(title: "Review project proposal", category: .work, priority: .urgent, dueDate: Date(), estimatedMinutes: 45, aiNote: "Block 2 hours for deep focus", isCompleted: false, rawInput: ""),
    NickenTask(title: "Buy groceries", category: .personal, priority: .medium, dueDate: Calendar.current.date(byAdding: .day, value: 1, to: Date()), estimatedMinutes: 30, aiNote: "Combine with gym trip nearby", isCompleted: false, rawInput: ""),
    NickenTask(title: "30-min workout", category: .health, priority: .high, dueDate: nil, estimatedMinutes: 30, aiNote: "Morning is best for energy", isCompleted: true, rawInput: "")
]

let sampleBriefing = DailyBriefing(
    date: Date(),
    message: "You have 2 priority tasks today, including a deadline. Tackle the proposal while your focus is sharp.",
    focusTaskIds: [],
    motivationalTip: "Start with the hardest task while your energy is highest."
)
