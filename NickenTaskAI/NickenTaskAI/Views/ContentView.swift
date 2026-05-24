import SwiftUI

struct ContentView: View {
    @StateObject private var vm = TaskViewModel()
    @State private var showAddTask = false
    @State private var selectedTab: TaskTab = .today

    enum TaskTab: String, CaseIterable {
        case today = "Today"
        case all = "All"
        case done = "Done"
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Color(hex: "#0D0D1A").ignoresSafeArea()

            VStack(spacing: 0) {
                headerSection
                briefingCard
                tabBar
                taskListSection
            }

            // Floating Add Button
            addButton
        }
        .onAppear { vm.load() }
        .sheet(isPresented: $showAddTask) {
            AddTaskView(vm: vm)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .alert("Error", isPresented: $vm.showError) {
            Button("OK") { vm.showError = false }
        } message: {
            Text(vm.errorMessage ?? "Something went wrong")
        }
    }

    // MARK: - Header
    private var headerSection: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(greetingText)
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.5))
                Text("NickenTask AI")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.white)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                // Progress ring
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.1), lineWidth: 4)
                    Circle()
                        .trim(from: 0, to: vm.completionPercentage)
                        .stroke(Color(hex: "#7B5EA7"), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(Int(vm.completionPercentage * 100))%")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                }
                .frame(width: 52, height: 52)

                if vm.streak > 0 {
                    Text("🔥 \(vm.streak) day streak")
                        .font(.system(size: 10))
                        .foregroundColor(.orange)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }

    // MARK: - AI Briefing Card
    @ViewBuilder
    private var briefingCard: some View {
        if let briefing = vm.briefing {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.caption)
                        .foregroundColor(Color(hex: "#7B5EA7"))
                    Text("AI Daily Briefing")
                        .font(.caption)
                        .foregroundColor(Color(hex: "#7B5EA7"))
                    Spacer()
                    Button {
                        Task { await vm.refreshBriefing() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.4))
                    }
                }

                Text(briefing.message)
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.85))
                    .lineSpacing(4)

                Text("💡 " + briefing.motivationalTip)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.5))
                    .italic()
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(hex: "#7B5EA7").opacity(0.12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color(hex: "#7B5EA7").opacity(0.25), lineWidth: 1)
                    )
            )
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        } else if vm.isLoadingBriefing {
            HStack(spacing: 10) {
                ProgressView().tint(Color(hex: "#7B5EA7"))
                Text("Claude is preparing your briefing...")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.4))
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
    }

    // MARK: - Tab Bar
    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(TaskTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedTab = tab
                    }
                } label: {
                    VStack(spacing: 4) {
                        Text(tab.rawValue)
                            .font(.subheadline)
                            .fontWeight(selectedTab == tab ? .semibold : .regular)
                            .foregroundColor(selectedTab == tab ? .white : .white.opacity(0.4))
                        if tab == .today {
                            Text("\(vm.todaysTasks.count)")
                                .font(.caption2)
                                .foregroundColor(selectedTab == tab ? Color(hex: "#7B5EA7") : .white.opacity(0.3))
                        } else if tab == .all {
                            Text("\(vm.incompleteTasks.count)")
                                .font(.caption2)
                                .foregroundColor(selectedTab == tab ? Color(hex: "#7B5EA7") : .white.opacity(0.3))
                        } else {
                            Text("\(vm.completedTasks.count)")
                                .font(.caption2)
                                .foregroundColor(selectedTab == tab ? Color(hex: "#7B5EA7") : .white.opacity(0.3))
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        selectedTab == tab
                        ? Color.white.opacity(0.06)
                        : Color.clear
                    )
                }
            }
        }
        .background(Color.white.opacity(0.03))
        .cornerRadius(12)
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    // MARK: - Task List
    @ViewBuilder
    private var taskListSection: some View {
        let displayTasks: [NickenTask] = {
            switch selectedTab {
            case .today: return vm.todaysTasks
            case .all: return vm.incompleteTasks
            case .done: return vm.completedTasks
            }
        }()

        if displayTasks.isEmpty {
            emptyState
        } else {
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(displayTasks) { task in
                        TaskRowView(
                            task: task,
                            onToggle: { vm.toggleComplete(task) },
                            onDelete: { vm.deleteTask(task) }
                        )
                    }

                    if selectedTab == .done && !vm.completedTasks.isEmpty {
                        Button("Clear Completed") {
                            withAnimation { vm.clearCompleted() }
                        }
                        .font(.subheadline)
                        .foregroundColor(.red.opacity(0.7))
                        .padding(.top, 8)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 100) // FAB clearance
            }
        }
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: selectedTab == .done ? "checkmark.circle" : "sparkles")
                .font(.system(size: 48))
                .foregroundColor(Color(hex: "#7B5EA7").opacity(0.5))
            Text(emptyStateMessage)
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.4))
                .multilineTextAlignment(.center)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(40)
    }

    // MARK: - FAB
    private var addButton: some View {
        Button {
            showAddTask = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 16, weight: .semibold))
                Text("Add Task")
                    .font(.system(size: 16, weight: .semibold))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .background(
                LinearGradient(
                    colors: [Color(hex: "#7B5EA7"), Color(hex: "#5B3E8B")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .cornerRadius(30)
            .shadow(color: Color(hex: "#7B5EA7").opacity(0.5), radius: 12, y: 6)
        }
        .padding(.trailing, 20)
        .padding(.bottom, 32)
    }

    // MARK: - Helpers
    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Good morning" }
        if hour < 17 { return "Good afternoon" }
        return "Good evening"
    }

    private var emptyStateMessage: String {
        switch selectedTab {
        case .today: return "Nothing due today.\nTap Add Task to get started."
        case .all: return "All clear!\nAdd your first task with AI."
        case .done: return "No completed tasks yet.\nStart checking things off!"
        }
    }
}
