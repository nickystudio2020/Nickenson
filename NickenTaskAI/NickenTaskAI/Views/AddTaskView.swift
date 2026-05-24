import SwiftUI

// MARK: - Add Task View
// AI-first input: type naturally and Claude parses everything.
// Falls back to manual form if user prefers.
struct AddTaskView: View {
    @ObservedObject var vm: TaskViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var inputText = ""
    @State private var useManualForm = false

    // Manual form fields
    @State private var manualTitle = ""
    @State private var manualCategory: TaskCategory = .other
    @State private var manualPriority: TaskPriority = .medium
    @State private var manualDueDate: Date = Date()
    @State private var manualHasDueDate = false

    @FocusState private var inputFocused: Bool

    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "#0D0D1A").ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        if !useManualForm {
                            aiInputSection
                        } else {
                            manualFormSection
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("New Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.white.opacity(0.7))
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(useManualForm ? "AI Mode" : "Manual") {
                        withAnimation { useManualForm.toggle() }
                    }
                    .foregroundColor(Color(hex: "#7B5EA7"))
                    .font(.subheadline)
                }
            }
        }
        .onAppear { inputFocused = true }
    }

    // MARK: - AI Input Section
    private var aiInputSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .foregroundColor(Color(hex: "#7B5EA7"))
                    Text("AI-Powered Input")
                        .font(.headline)
                        .foregroundColor(.white)
                }
                Text("Type naturally — Claude will parse the task, deadline, category, and priority automatically.")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.5))
            }

            // Text field
            VStack(alignment: .leading, spacing: 8) {
                TextEditor(text: $inputText)
                    .focused($inputFocused)
                    .frame(minHeight: 120)
                    .padding(12)
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(12)
                    .foregroundColor(.white)
                    .scrollContentBackground(.hidden)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color(hex: "#7B5EA7").opacity(0.4), lineWidth: 1)
                    )

                if inputText.isEmpty {
                    Text("Examples:\n• \"Call dentist tomorrow at 3pm\"\n• \"Finish report by Friday, high priority\"\n• \"Buy groceries this weekend\"")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.3))
                        .padding(.horizontal, 4)
                }
            }

            // Add Button
            Button {
                Task {
                    await vm.addTask(rawInput: inputText)
                    if !vm.showError { dismiss() }
                }
            } label: {
                HStack(spacing: 10) {
                    if vm.isParsingTask {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(0.9)
                        Text("Claude is thinking...")
                    } else {
                        Image(systemName: "sparkles")
                        Text("Add with AI")
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(
                    inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || vm.isParsingTask
                    ? Color(hex: "#7B5EA7").opacity(0.3)
                    : Color(hex: "#7B5EA7")
                )
                .foregroundColor(.white)
                .cornerRadius(14)
                .font(.headline)
            }
            .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || vm.isParsingTask)
        }
    }

    // MARK: - Manual Form Section
    private var manualFormSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Title
            VStack(alignment: .leading, spacing: 8) {
                Text("Task Title")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.5))
                    .textCase(.uppercase)
                TextField("What needs to be done?", text: $manualTitle)
                    .padding(14)
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(10)
                    .foregroundColor(.white)
                    .tint(Color(hex: "#7B5EA7"))
            }

            // Category
            VStack(alignment: .leading, spacing: 8) {
                Text("Category")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.5))
                    .textCase(.uppercase)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
                    ForEach(TaskCategory.allCases, id: \.self) { cat in
                        Button {
                            manualCategory = cat
                        } label: {
                            VStack(spacing: 4) {
                                Text(cat.emoji).font(.title3)
                                Text(cat.rawValue).font(.caption2).lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(manualCategory == cat ? Color(hex: "#7B5EA7").opacity(0.4) : Color.white.opacity(0.05))
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(manualCategory == cat ? Color(hex: "#7B5EA7") : .clear, lineWidth: 1.5)
                            )
                        }
                        .foregroundColor(.white)
                    }
                }
            }

            // Priority
            VStack(alignment: .leading, spacing: 8) {
                Text("Priority")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.5))
                    .textCase(.uppercase)
                HStack(spacing: 10) {
                    ForEach(TaskPriority.allCases, id: \.self) { p in
                        Button {
                            manualPriority = p
                        } label: {
                            HStack(spacing: 6) {
                                Circle().fill(Color(hex: p.color)).frame(width: 8, height: 8)
                                Text(p.label).font(.subheadline)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(manualPriority == p ? Color(hex: p.color).opacity(0.2) : Color.white.opacity(0.05))
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(manualPriority == p ? Color(hex: p.color) : .clear, lineWidth: 1.5)
                            )
                        }
                        .foregroundColor(.white)
                    }
                }
            }

            // Due Date
            VStack(alignment: .leading, spacing: 8) {
                Toggle(isOn: $manualHasDueDate) {
                    Text("Due Date")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.5))
                        .textCase(.uppercase)
                }
                .tint(Color(hex: "#7B5EA7"))

                if manualHasDueDate {
                    DatePicker("", selection: $manualDueDate, displayedComponents: [.date])
                        .datePickerStyle(.compact)
                        .colorScheme(.dark)
                        .tint(Color(hex: "#7B5EA7"))
                }
            }

            // Add Button
            Button {
                vm.addTaskManually(
                    title: manualTitle,
                    category: manualCategory,
                    priority: manualPriority,
                    dueDate: manualHasDueDate ? manualDueDate : nil
                )
                dismiss()
            } label: {
                Text("Add Task")
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(manualTitle.isEmpty ? Color(hex: "#7B5EA7").opacity(0.3) : Color(hex: "#7B5EA7"))
                    .foregroundColor(.white)
                    .cornerRadius(14)
                    .font(.headline)
            }
            .disabled(manualTitle.isEmpty)
        }
    }
}
