import WidgetKit
import SwiftUI

// MARK: - Main Widget View (routes to size-specific views)
struct TodoWidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    let entry: TodoEntry

    var body: some View {
        switch family {
        case .systemSmall:
            SmallWidgetView(entry: entry)
        case .systemMedium:
            MediumWidgetView(entry: entry)
        case .systemLarge:
            LargeWidgetView(entry: entry)
        default:
            SmallWidgetView(entry: entry)
        }
    }
}

// MARK: - Small Widget
// Shows top-priority task + AI tip or completion state
struct SmallWidgetView: View {
    let entry: TodoEntry

    private var topTask: NickenTask? {
        entry.tasks
            .filter { !$0.isCompleted }
            .sorted { $0.priority.rawValue > $1.priority.rawValue }
            .first
    }

    var body: some View {
        ZStack {
            Color(hex: "#0D0D1A")

            VStack(alignment: .leading, spacing: 0) {
                // Header
                HStack(spacing: 4) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 9))
                        .foregroundColor(Color(hex: "#7B5EA7"))
                    Text("NickenTask")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(Color(hex: "#7B5EA7"))
                    Spacer()
                    // Progress ring
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.1), lineWidth: 2.5)
                        Circle()
                            .trim(from: 0, to: entry.completionPercentage)
                            .stroke(Color(hex: "#7B5EA7"), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text("\(Int(entry.completionPercentage * 100))%")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .frame(width: 28, height: 28)
                }
                .padding(.bottom, 10)

                if let task = topTask {
                    // Priority badge
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color(hex: task.priority.color))
                            .frame(width: 6, height: 6)
                        Text(task.priority.label.uppercased())
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(Color(hex: task.priority.color))
                    }
                    .padding(.bottom, 4)

                    // Task title
                    Text(task.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer()

                    // Due
                    if task.dueDate != nil {
                        Text(task.dueDateLabel)
                            .font(.system(size: 10))
                            .foregroundColor(task.isOverdue ? Color(hex: "#D0021B") : .white.opacity(0.4))
                    }

                    // Tip from briefing
                    if let tip = entry.briefing?.motivationalTip {
                        Text("💡 \(tip)")
                            .font(.system(size: 9))
                            .foregroundColor(Color(hex: "#7B5EA7").opacity(0.7))
                            .lineLimit(2)
                            .padding(.top, 4)
                    }
                } else {
                    Spacer()
                    VStack(spacing: 4) {
                        Text("🎉")
                            .font(.title2)
                        Text("All done!")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white)
                        if entry.streak > 0 {
                            Text("🔥 \(entry.streak) day streak")
                                .font(.system(size: 10))
                                .foregroundColor(.orange)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    Spacer()
                }
            }
            .padding(14)
        }
        .containerBackground(Color(hex: "#0D0D1A"), for: .widget)
    }
}

// MARK: - Medium Widget
// Shows AI briefing message + top 3 tasks
struct MediumWidgetView: View {
    let entry: TodoEntry

    private var topTasks: [NickenTask] {
        entry.tasks
            .filter { !$0.isCompleted }
            .sorted { $0.priority.rawValue > $1.priority.rawValue }
            .prefix(3)
            .map { $0 }
    }

    var body: some View {
        ZStack {
            Color(hex: "#0D0D1A")

            HStack(spacing: 14) {
                // Left: briefing + stats
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 4) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 10))
                            .foregroundColor(Color(hex: "#7B5EA7"))
                        Text("AI Focus")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(Color(hex: "#7B5EA7"))
                    }

                    if let briefing = entry.briefing {
                        Text(briefing.message)
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.8))
                            .lineLimit(4)
                            .lineSpacing(2)
                    } else {
                        Text("Add tasks and set your\nClaude API key to get\nAI-powered insights.")
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.4))
                    }

                    Spacer()

                    // Progress bar
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(Int(entry.completionPercentage * 100))% complete")
                            .font(.system(size: 9))
                            .foregroundColor(.white.opacity(0.4))
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.white.opacity(0.1))
                                    .frame(height: 4)
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color(hex: "#7B5EA7"))
                                    .frame(width: geo.size.width * entry.completionPercentage, height: 4)
                            }
                        }
                        .frame(height: 4)
                    }
                }
                .frame(maxWidth: .infinity)

                // Divider
                Rectangle()
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 1)

                // Right: top tasks
                VStack(alignment: .leading, spacing: 6) {
                    Text("UP NEXT")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.white.opacity(0.3))
                        .kerning(0.5)

                    if topTasks.isEmpty {
                        Text("All tasks complete! 🎉")
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.4))
                    } else {
                        ForEach(topTasks) { task in
                            WidgetTaskRow(task: task)
                        }
                    }
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            }
            .padding(14)
        }
        .containerBackground(Color(hex: "#0D0D1A"), for: .widget)
    }
}

// MARK: - Large Widget
// Full smart task board with categories
struct LargeWidgetView: View {
    let entry: TodoEntry

    private var incompleteTasks: [NickenTask] {
        entry.tasks
            .filter { !$0.isCompleted }
            .sorted { $0.priority.rawValue > $1.priority.rawValue }
    }

    private var tasksByCategory: [(TaskCategory, [NickenTask])] {
        let cats = TaskCategory.allCases
        return cats.compactMap { cat in
            let catTasks = incompleteTasks.filter { $0.category == cat }
            return catTasks.isEmpty ? nil : (cat, catTasks)
        }
    }

    var body: some View {
        ZStack {
            Color(hex: "#0D0D1A")

            VStack(alignment: .leading, spacing: 12) {
                // Header
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkles")
                            .foregroundColor(Color(hex: "#7B5EA7"))
                            .font(.system(size: 12))
                        Text("NickenTask AI")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                    }
                    Spacer()
                    if entry.streak > 0 {
                        Text("🔥 \(entry.streak)")
                            .font(.system(size: 11))
                            .foregroundColor(.orange)
                    }
                    // Progress ring
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.1), lineWidth: 3)
                        Circle()
                            .trim(from: 0, to: entry.completionPercentage)
                            .stroke(Color(hex: "#7B5EA7"), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text("\(Int(entry.completionPercentage * 100))%")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .frame(width: 34, height: 34)
                }

                // AI Briefing
                if let briefing = entry.briefing {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 10))
                            .foregroundColor(Color(hex: "#7B5EA7"))
                            .padding(.top, 1)
                        Text(briefing.message)
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.7))
                            .lineLimit(2)
                    }
                    .padding(10)
                    .background(Color(hex: "#7B5EA7").opacity(0.1))
                    .cornerRadius(10)
                }

                // Task groups
                if incompleteTasks.isEmpty {
                    Spacer()
                    VStack(spacing: 8) {
                        Text("🎉")
                            .font(.largeTitle)
                        Text("You crushed it today!")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.white)
                        if entry.streak > 0 {
                            Text("🔥 \(entry.streak)-day streak")
                                .font(.system(size: 12))
                                .foregroundColor(.orange)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    Spacer()
                } else {
                    ScrollView {
                        ForEach(tasksByCategory.prefix(3), id: \.0) { category, tasks in
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(category.emoji) \(category.rawValue)")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(.white.opacity(0.4))
                                    .textCase(.uppercase)
                                    .kerning(0.3)

                                ForEach(tasks.prefix(2)) { task in
                                    WidgetTaskRow(task: task, showCategory: false)
                                }
                            }
                        }
                    }
                }
            }
            .padding(14)
        }
        .containerBackground(Color(hex: "#0D0D1A"), for: .widget)
    }
}

// MARK: - Shared Widget Task Row
struct WidgetTaskRow: View {
    let task: NickenTask
    var showCategory: Bool = true

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .stroke(Color(hex: task.priority.color).opacity(0.7), lineWidth: 1.5)
                .frame(width: 14, height: 14)

            Text(task.title)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.85))
                .lineLimit(1)

            Spacer()

            if task.dueDate != nil {
                Text(task.dueDateLabel)
                    .font(.system(size: 9))
                    .foregroundColor(task.isOverdue ? Color(hex: "#D0021B") : .white.opacity(0.3))
            }
        }
    }
}

// MARK: - Color Helper
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255, opacity: Double(a) / 255)
    }
}
