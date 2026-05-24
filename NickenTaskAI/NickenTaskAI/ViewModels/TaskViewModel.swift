import Foundation
import SwiftUI
import WidgetKit

@MainActor
final class TaskViewModel: ObservableObject {
    @Published var tasks: [NickenTask] = []
    @Published var briefing: DailyBriefing?
    @Published var rankedTaskIds: [UUID] = []
    @Published var isParsingTask = false
    @Published var isLoadingBriefing = false
    @Published var errorMessage: String?
    @Published var showError = false

    private let ai = AIService.shared
    private let storage = PersistenceService.shared

    // MARK: - Computed
    var incompleteTasks: [NickenTask] {
        let incomplete = tasks.filter { !$0.isCompleted }
        if rankedTaskIds.isEmpty { return incomplete }
        let ranked = rankedTaskIds.compactMap { id in incomplete.first { $0.id == id } }
        let unranked = incomplete.filter { t in !rankedTaskIds.contains(t.id) }
        return ranked + unranked
    }

    var completedTasks: [NickenTask] {
        tasks.filter { $0.isCompleted }.sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }
    }

    var todaysTasks: [NickenTask] {
        incompleteTasks.filter { $0.isDueToday || $0.isOverdue }
    }

    var completionPercentage: Double {
        guard !tasks.isEmpty else { return 0 }
        return Double(tasks.filter { $0.isCompleted }.count) / Double(tasks.count)
    }

    var streak: Int { storage.loadStreak() }

    // MARK: - Load
    func load() {
        tasks = storage.loadTasks()
        briefing = storage.loadBriefing()
        Task { await refreshBriefingIfNeeded() }
    }

    // MARK: - Add Task via AI
    func addTask(rawInput: String) async {
        isParsingTask = true
        defer { isParsingTask = false }

        do {
            let parsed = try await ai.parseTask(from: rawInput)
            var task = NickenTask(
                title: parsed.title,
                category: parsed.category,
                priority: parsed.priority,
                dueDate: parsed.dueDate,
                estimatedMinutes: parsed.estimatedMinutes,
                aiNote: parsed.aiNote,
                rawInput: rawInput
            )
            tasks.insert(task, at: 0)
            persist()
            await smartRankAsync()
        } catch {
            showError(error)
        }
    }

    // MARK: - Add Task Manually (no AI)
    func addTaskManually(title: String, category: TaskCategory, priority: TaskPriority, dueDate: Date?) {
        let task = NickenTask(
            title: title,
            category: category,
            priority: priority,
            dueDate: dueDate,
            estimatedMinutes: 30,
            aiNote: "",
            rawInput: title
        )
        tasks.insert(task, at: 0)
        persist()
    }

    // MARK: - Complete Task
    func toggleComplete(_ task: NickenTask) {
        guard let idx = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[idx].isCompleted.toggle()
        tasks[idx].completedAt = tasks[idx].isCompleted ? Date() : nil
        persist()
        if tasks[idx].isCompleted {
            let todayCount = completedTasks.filter {
                Calendar.current.isDateInToday($0.completedAt ?? .distantPast)
            }.count
            storage.updateStreak(completedToday: todayCount)
        }
    }

    // MARK: - Delete Task
    func deleteTask(_ task: NickenTask) {
        tasks.removeAll { $0.id == task.id }
        persist()
    }

    func deleteTasks(at offsets: IndexSet, from list: [NickenTask]) {
        let ids = offsets.map { list[$0].id }
        tasks.removeAll { ids.contains($0.id) }
        persist()
    }

    // MARK: - Smart Rank
    func smartRankAsync() async {
        guard tasks.count > 1 else { return }
        do {
            rankedTaskIds = try await ai.smartRank(tasks: tasks)
        } catch {
            // Silent fail — default ordering stays
        }
    }

    // MARK: - Daily Briefing
    func refreshBriefingIfNeeded() async {
        guard briefing == nil else { return }
        guard !tasks.isEmpty else { return }
        isLoadingBriefing = true
        defer { isLoadingBriefing = false }
        do {
            let newBriefing = try await ai.generateBriefing(tasks: tasks)
            briefing = newBriefing
            storage.saveBriefing(newBriefing)
        } catch {
            // Non-critical — fail silently
        }
    }

    func refreshBriefing() async {
        briefing = nil
        isLoadingBriefing = true
        defer { isLoadingBriefing = false }
        do {
            let newBriefing = try await ai.generateBriefing(tasks: tasks)
            briefing = newBriefing
            storage.saveBriefing(newBriefing)
        } catch {
            showError(error)
        }
    }

    // MARK: - Clear Completed
    func clearCompleted() {
        tasks.removeAll { $0.isCompleted }
        persist()
    }

    // MARK: - Private
    private func persist() {
        storage.saveTasks(tasks)
        // Reload widget timeline
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func showError(_ error: Error) {
        errorMessage = error.localizedDescription
        showError = true
    }
}
