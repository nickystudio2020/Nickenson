import SwiftUI

struct TaskRowView: View {
    let task: NickenTask
    let onToggle: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            // Completion circle
            Button(action: onToggle) {
                ZStack {
                    Circle()
                        .stroke(
                            task.isCompleted ? Color(hex: "#7B5EA7") : Color(hex: task.priority.color).opacity(0.6),
                            lineWidth: 2
                        )
                        .frame(width: 26, height: 26)
                    if task.isCompleted {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Color(hex: "#7B5EA7"))
                    }
                }
            }
            .buttonStyle(.plain)

            // Content
            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.body)
                    .foregroundColor(task.isCompleted ? .white.opacity(0.35) : .white)
                    .strikethrough(task.isCompleted)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    // Category
                    Text("\(task.category.emoji) \(task.category.rawValue)")
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.4))

                    // Due date
                    if task.dueDate != nil {
                        Text(task.dueDateLabel)
                            .font(.caption2)
                            .foregroundColor(task.isOverdue ? Color(hex: "#D0021B") : .white.opacity(0.4))
                    }

                    // Time estimate
                    Text("~\(task.estimatedMinutes)min")
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.3))
                }

                // AI Note
                if !task.aiNote.isEmpty && !task.isCompleted {
                    Text("💡 \(task.aiNote)")
                        .font(.caption)
                        .foregroundColor(Color(hex: "#7B5EA7").opacity(0.8))
                        .lineLimit(2)
                        .padding(.top, 2)
                }
            }

            Spacer()

            // Priority indicator
            if !task.isCompleted {
                VStack(spacing: 4) {
                    Circle()
                        .fill(Color(hex: task.priority.color))
                        .frame(width: 8, height: 8)
                    Text(task.priority.label)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundColor(Color(hex: task.priority.color))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.white.opacity(task.isCompleted ? 0.03 : 0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(
                            task.isOverdue ? Color(hex: "#D0021B").opacity(0.3) : Color.clear,
                            lineWidth: 1
                        )
                )
        )
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive, action: onDelete) {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}
