# NickenTask AI — iPhone To-Do App with Claude AI + Widgets

An intelligent iPhone to-do app powered by Claude AI that organizes your tasks smartly and displays them as home screen widgets.

---

## How It Works — Smart Features

### 1. Natural Language Task Input
Type like a human, not a form. Claude parses everything automatically:

| You type | App creates |
|----------|-------------|
| `"Call dentist tomorrow at 3pm"` | Task + due date tomorrow + Health category + Medium priority |
| `"Finish quarterly report by Friday, urgent"` | Work category + Urgent priority + Friday deadline |
| `"Buy groceries this weekend"` | Personal category + weekend due date + estimated 30min |

### 2. Smart Priority Engine
Claude scores each task on 4 levels:
- 🔴 **Urgent** — deadline words (ASAP, tonight, overdue), blocking tasks
- 🟠 **High** — due this week, important keywords
- 🟡 **Medium** — general tasks with loose deadlines
- 🔵 **Low** — someday/maybe tasks

### 3. Time-of-Day Smart Ranking
Claude re-orders your task list based on when it's best to do each type:
- 🌅 **Morning (6–12)**: Deep work, creative tasks, complex decisions
- ☀️ **Afternoon (12–17)**: Meetings, calls, collaborative tasks
- 🌙 **Evening (17–22)**: Light admin, emails, planning

### 4. Daily AI Briefing
Each morning Claude generates a personalized message summarizing:
- What you should focus on today
- A motivational productivity tip
- Context about your deadline landscape

### 5. Completion Streaks
Tracks daily completion streaks to build habits. 🔥

---

## Widget Sizes

### Small Widget
- Top priority task + priority badge
- Progress ring (% of tasks done)
- AI tip from daily briefing

### Medium Widget
- Left panel: AI briefing message + progress bar
- Right panel: Top 3 upcoming tasks with due dates

### Large Widget
- Full smart board grouped by category
- AI briefing header
- All incomplete tasks across categories

---

## Setup in Xcode

### Prerequisites
- Xcode 15+
- iOS 17+ deployment target
- Anthropic API key from [console.anthropic.com](https://console.anthropic.com)

### Steps

1. **Open in Xcode**
   ```
   File → Open → select NickenTaskAI/
   ```

2. **Create the Xcode project**
   - Create a new iOS App project named `NickenTaskAI`
   - Bundle ID: `com.nickenstudio.NickenTaskAI`
   - Add a Widget Extension target named `TodoWidget`
   - Bundle ID: `com.nickenstudio.NickenTaskAI.widget`

3. **Add AppGroup**
   - In both targets (NickenTaskAI + TodoWidget):
   - Signing & Capabilities → + Capability → App Groups
   - Add: `group.com.nickenstudio.NickenTaskAI`

4. **Add source files**
   - Copy `Shared/TaskModel.swift` to both targets (check both checkboxes)
   - Copy `TodoWidget/TodoWidgetEntryView.swift` — add `ColorExtension.swift` to widget target too
   - All other files go to their respective targets

5. **Run the app**
   - Launch on iPhone or Simulator
   - Go to Settings (gear icon) → enter your Claude API key
   - Add a task using natural language

6. **Add the widget**
   - Long-press home screen → + → NickenTask AI
   - Choose Small, Medium, or Large

---

## Architecture

```
NickenTaskAI/
├── Shared/
│   └── TaskModel.swift          # NickenTask, TaskPriority, TaskCategory, DailyBriefing
├── NickenTaskAI/
│   ├── App/
│   │   └── NickenTaskAIApp.swift
│   ├── Views/
│   │   ├── ContentView.swift    # Main screen with tab bar + briefing card
│   │   ├── AddTaskView.swift    # AI input + manual fallback form
│   │   ├── TaskRowView.swift    # Individual task row with swipe actions
│   │   └── SettingsView.swift   # API key + app info
│   ├── ViewModels/
│   │   └── TaskViewModel.swift  # All state + AI calls
│   ├── Services/
│   │   ├── AIService.swift      # Claude API integration
│   │   └── PersistenceService.swift  # AppGroup UserDefaults
│   └── Shared/
│       └── ColorExtension.swift # Hex color helper
└── TodoWidget/
    ├── TodoWidget.swift          # WidgetKit provider + timeline
    └── TodoWidgetEntryView.swift # Small/Medium/Large widget views
```

---

## AI Prompts Used

| Feature | Model | What it does |
|---------|-------|--------------|
| Task parsing | claude-sonnet-4-6 | Extracts title, category, priority, due date, time estimate, tip |
| Smart ranking | claude-sonnet-4-6 | Re-orders task list by urgency + energy match |
| Daily briefing | claude-sonnet-4-6 | Generates personalized morning message + productivity tip |

---

## Color Palette

| Color | Hex | Usage |
|-------|-----|-------|
| Background | `#0D0D1A` | Dark deep blue-black |
| Primary | `#7B5EA7` | Purple — AI/brand actions |
| Urgent | `#D0021B` | Red — overdue/urgent |
| High | `#E8703A` | Orange — high priority |
| Medium | `#F5A623` | Yellow — medium priority |
| Low | `#4A90D9` | Blue — low priority |
