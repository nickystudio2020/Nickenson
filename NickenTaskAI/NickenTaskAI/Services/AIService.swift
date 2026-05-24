import Foundation

// MARK: - Claude AI Service
// Handles all AI-powered task parsing, prioritization, and daily briefings.
// Uses Claude claude-sonnet-4-6 via Anthropic API with streaming disabled for simplicity.
final class AIService: ObservableObject {
    static let shared = AIService()

    private let apiBaseURL = "https://api.anthropic.com/v1/messages"
    private let model = "claude-sonnet-4-6"
    private var apiKey: String {
        // Store in Keychain in production; using UserDefaults here for prototype
        UserDefaults(suiteName: AppGroupKeys.appGroupID)?.string(forKey: "claude_api_key") ?? ""
    }

    // MARK: - Parse Natural Language Task
    func parseTask(from input: String) async throws -> AIParsedTask {
        let today = Date()
        let formatter = ISO8601DateFormatter()
        let dateStr = formatter.string(from: today)

        let systemPrompt = """
        You are a smart task parser for a to-do app. Today is \(dateStr).
        Parse the user's natural language input into structured task data.
        Respond ONLY with valid JSON in this exact format:
        {
          "title": "Clean task title",
          "category": "Work|Personal|Health|Finance|Social|Learning|Home|Other",
          "priority": 1-4 (1=Low, 2=Medium, 3=High, 4=Urgent),
          "dueDateISO": "2024-12-31T00:00:00Z or null",
          "estimatedMinutes": 15-480,
          "aiNote": "One helpful tip or observation about this task"
        }
        Be smart about detecting urgency words (ASAP, urgent, deadline, due, by, tomorrow, tonight, this week).
        Estimate realistic time for each task type.
        """

        let response = try await callClaude(system: systemPrompt, user: input)
        return try decodeParsedTask(from: response)
    }

    // MARK: - Generate Daily Briefing
    func generateBriefing(tasks: [NickenTask]) async throws -> DailyBriefing {
        let incompleteTasks = tasks.filter { !$0.isCompleted }
        let taskSummary = incompleteTasks.prefix(10).map { task in
            "- \(task.title) [Priority: \(task.priority.label), Due: \(task.dueDateLabel), Category: \(task.category.rawValue)]"
        }.joined(separator: "\n")

        let hour = Calendar.current.component(.hour, from: Date())
        let timeOfDay = hour < 12 ? "morning" : hour < 17 ? "afternoon" : "evening"

        let systemPrompt = """
        You are an AI productivity coach for a to-do app. Generate a brief, motivating daily briefing.
        Respond ONLY with valid JSON:
        {
          "message": "Personalized 2-sentence morning/day message referencing their actual tasks",
          "motivationalTip": "One actionable productivity tip for today (max 20 words)"
        }
        Be warm, specific, and mention actual task themes. Keep it under 50 words total.
        It is currently \(timeOfDay).
        """

        let userMessage = taskSummary.isEmpty
            ? "I have no tasks today. Give me a fresh start message."
            : "My current tasks:\n\(taskSummary)"

        let response = try await callClaude(system: systemPrompt, user: userMessage)

        struct BriefingResponse: Codable {
            let message: String
            let motivationalTip: String
        }

        let briefingData = try decodeJSON(BriefingResponse.self, from: response)
        let focusIds = incompleteTasks
            .filter { $0.priority == .urgent || $0.priority == .high || $0.isDueToday }
            .prefix(3)
            .map { $0.id }

        return DailyBriefing(
            date: Date(),
            message: briefingData.message,
            focusTaskIds: Array(focusIds),
            motivationalTip: briefingData.motivationalTip
        )
    }

    // MARK: - Smart Re-rank Tasks
    func smartRank(tasks: [NickenTask]) async throws -> [UUID] {
        let incompleteTasks = tasks.filter { !$0.isCompleted }
        guard !incompleteTasks.isEmpty else { return [] }

        let hour = Calendar.current.component(.hour, from: Date())
        let taskList = incompleteTasks.enumerated().map { i, t in
            "\(i): \(t.title) [P:\(t.priority.rawValue), Cat:\(t.category.rawValue), Due:\(t.dueDateLabel), Est:\(t.estimatedMinutes)min]"
        }.joined(separator: "\n")

        let systemPrompt = """
        You are a smart task scheduler. Current hour: \(hour):00.
        Rank these tasks by what the user should do FIRST right now.
        Consider: urgency, deadlines, energy match for time of day, dependencies.
        Morning (6-12): cognitive/complex tasks. Afternoon (12-17): meetings/calls. Evening (17-22): light tasks.
        Respond ONLY with a JSON array of the original indices in ranked order: [2, 0, 3, 1, ...]
        """

        let response = try await callClaude(system: systemPrompt, user: taskList)
        let indices = try decodeJSON([Int].self, from: response)
        return indices.compactMap { i in
            guard i < incompleteTasks.count else { return nil }
            return incompleteTasks[i].id
        }
    }

    // MARK: - Private: Call Claude API
    private func callClaude(system: String, user: String) async throws -> String {
        guard !apiKey.isEmpty else {
            throw AIError.missingAPIKey
        }

        var request = URLRequest(url: URL(string: apiBaseURL)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.timeoutInterval = 30

        let body: [String: Any] = [
            "model": model,
            "max_tokens": 512,
            "system": system,
            "messages": [["role": "user", "content": user]]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIError.networkError("Invalid response")
        }

        guard httpResponse.statusCode == 200 else {
            let errorText = String(data: data, encoding: .utf8) ?? "Unknown error"
            if httpResponse.statusCode == 401 {
                throw AIError.missingAPIKey
            }
            throw AIError.networkError("HTTP \(httpResponse.statusCode): \(errorText)")
        }

        struct ClaudeResponse: Codable {
            struct Content: Codable {
                let text: String
            }
            let content: [Content]
        }

        let claudeResponse = try JSONDecoder().decode(ClaudeResponse.self, from: data)
        return claudeResponse.content.first?.text ?? ""
    }

    // MARK: - Private: Decode Helpers
    private func decodeParsedTask(from json: String) throws -> AIParsedTask {
        struct RawParsed: Codable {
            let title: String
            let category: String
            let priority: Int
            let dueDateISO: String?
            let estimatedMinutes: Int
            let aiNote: String
        }

        let raw = try decodeJSON(RawParsed.self, from: json)
        let category = TaskCategory(rawValue: raw.category) ?? .other
        let priority = TaskPriority(rawValue: raw.priority) ?? .medium
        var dueDate: Date? = nil
        if let dateStr = raw.dueDateISO {
            dueDate = ISO8601DateFormatter().date(from: dateStr)
        }

        return AIParsedTask(
            title: raw.title,
            category: category,
            priority: priority,
            dueDate: dueDate,
            estimatedMinutes: max(5, min(480, raw.estimatedMinutes)),
            aiNote: raw.aiNote
        )
    }

    private func decodeJSON<T: Codable>(_ type: T.Type, from text: String) throws -> T {
        // Extract JSON from markdown code blocks if present
        var jsonText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if jsonText.hasPrefix("```") {
            let lines = jsonText.components(separatedBy: "\n")
            jsonText = lines.dropFirst().dropLast().joined(separator: "\n")
        }

        guard let data = jsonText.data(using: .utf8) else {
            throw AIError.parseError("Could not encode response as UTF-8")
        }
        return try JSONDecoder().decode(type, from: data)
    }
}

// MARK: - AI Error
enum AIError: LocalizedError {
    case missingAPIKey
    case networkError(String)
    case parseError(String)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Claude API key not set. Add it in Settings."
        case .networkError(let msg):
            return "Network error: \(msg)"
        case .parseError(let msg):
            return "Could not parse AI response: \(msg)"
        }
    }
}
