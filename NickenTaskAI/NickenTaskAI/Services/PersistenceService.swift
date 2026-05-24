import Foundation

// MARK: - Persistence Service
// Uses UserDefaults with AppGroup so the widget extension can read the same data.
final class PersistenceService {
    static let shared = PersistenceService()

    private var defaults: UserDefaults? {
        UserDefaults(suiteName: AppGroupKeys.appGroupID)
    }

    // MARK: - Tasks
    func saveTasks(_ tasks: [NickenTask]) {
        guard let data = try? JSONEncoder().encode(tasks) else { return }
        defaults?.set(data, forKey: AppGroupKeys.tasksKey)
        defaults?.set(Date(), forKey: AppGroupKeys.lastSyncKey)
    }

    func loadTasks() -> [NickenTask] {
        guard let data = defaults?.data(forKey: AppGroupKeys.tasksKey),
              let tasks = try? JSONDecoder().decode([NickenTask].self, from: data)
        else { return [] }
        return tasks
    }

    // MARK: - Daily Briefing
    func saveBriefing(_ briefing: DailyBriefing) {
        guard let data = try? JSONEncoder().encode(briefing) else { return }
        defaults?.set(data, forKey: AppGroupKeys.briefingKey)
    }

    func loadBriefing() -> DailyBriefing? {
        guard let data = defaults?.data(forKey: AppGroupKeys.briefingKey),
              let briefing = try? JSONDecoder().decode(DailyBriefing.self, from: data)
        else { return nil }
        // Return nil if briefing is stale (not from today)
        guard Calendar.current.isDateInToday(briefing.date) else { return nil }
        return briefing
    }

    // MARK: - Completion Streak
    func loadStreak() -> Int {
        defaults?.integer(forKey: AppGroupKeys.streakKey) ?? 0
    }

    func updateStreak(completedToday: Int) {
        let current = loadStreak()
        if completedToday > 0 {
            defaults?.set(current + 1, forKey: AppGroupKeys.streakKey)
        }
    }

    // MARK: - API Key
    func saveAPIKey(_ key: String) {
        defaults?.set(key, forKey: "claude_api_key")
    }

    func loadAPIKey() -> String {
        defaults?.string(forKey: "claude_api_key") ?? ""
    }
}
