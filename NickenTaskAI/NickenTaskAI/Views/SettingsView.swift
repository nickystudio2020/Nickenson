import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var apiKey: String = ""
    @State private var saved = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "#0D0D1A").ignoresSafeArea()

                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "key.fill")
                                .foregroundColor(Color(hex: "#7B5EA7"))
                            Text("Claude API Key")
                                .font(.headline)
                                .foregroundColor(.white)
                        }
                        Text("Required for AI task parsing, smart ranking, and daily briefings.\nGet your key at console.anthropic.com")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.5))
                            .lineSpacing(3)

                        SecureField("sk-ant-...", text: $apiKey)
                            .padding(14)
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(10)
                            .foregroundColor(.white)
                            .tint(Color(hex: "#7B5EA7"))
                            .autocorrectionDisabled()
                    }

                    Button {
                        PersistenceService.shared.saveAPIKey(apiKey)
                        withAnimation {
                            saved = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                saved = false
                            }
                        }
                    } label: {
                        Text(saved ? "✓ Saved!" : "Save API Key")
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(saved ? Color.green.opacity(0.8) : Color(hex: "#7B5EA7"))
                            .foregroundColor(.white)
                            .cornerRadius(12)
                            .font(.headline)
                    }
                    .disabled(apiKey.isEmpty)

                    Divider().background(Color.white.opacity(0.1))

                    VStack(alignment: .leading, spacing: 12) {
                        Text("About NickenTask AI")
                            .font(.headline)
                            .foregroundColor(.white)

                        InfoRow(icon: "sparkles", title: "AI Parsing", detail: "Claude reads natural language and extracts task details automatically")
                        InfoRow(icon: "arrow.up.arrow.down", title: "Smart Ranking", detail: "Tasks re-ordered by urgency + your energy at each time of day")
                        InfoRow(icon: "sun.max.fill", title: "Daily Briefing", detail: "Morning AI message summarizing your focus for the day")
                        InfoRow(icon: "rectangle.grid.2x2.fill", title: "Widgets", detail: "3 sizes — small, medium, large — updated live from your task list")
                    }

                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(Color(hex: "#7B5EA7"))
                }
            }
        }
        .onAppear {
            apiKey = PersistenceService.shared.loadAPIKey()
        }
    }
}

private struct InfoRow: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(Color(hex: "#7B5EA7"))
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline).foregroundColor(.white)
                Text(detail).font(.caption).foregroundColor(.white.opacity(0.45)).lineSpacing(2)
            }
        }
    }
}
