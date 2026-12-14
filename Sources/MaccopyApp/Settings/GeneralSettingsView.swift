import SwiftUI

struct GeneralSettingsView: View {
    let openSetupWizard: () -> Void

    @EnvironmentObject private var preferences: PreferencesManager
    @EnvironmentObject private var store: ClipboardStore
    @State private var isConfirmingClear = false

    var body: some View {
        Form {
            Section {
                LabeledContent("Open history") {
                    Text(preferences.hotkey.displayString)
                        .font(.body.monospaced())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(RoundedRectangle(cornerRadius: 5).fill(Color.secondary.opacity(0.15)))
                        .accessibilityLabel(preferences.hotkey.displayString)
                }
                Toggle("Open at login", isOn: $preferences.launchAtLogin)
            }
            Section("History") {
                Stepper(value: $preferences.maxHistory, in: 10...1000, step: 10) {
                    LabeledContent("Keep", value: "\(preferences.maxHistory) items")
                }
                .accessibilityLabel("Items to keep")
                .accessibilityValue("\(preferences.maxHistory)")
                ICloudSyncToggle()
                LabeledContent("Clear history") {
                    Button("Clear History…", role: .destructive) { isConfirmingClear = true }
                }
            }
            Section {
                LabeledContent("Setup") {
                    Button("Open Setup Wizard…", action: openSetupWizard)
                }
            }
        }
        .formStyle(.grouped)
        .confirmationDialog("Clear history?", isPresented: $isConfirmingClear) {
            Button("Clear History", role: .destructive, action: store.clear)
        } message: {
            let count = store.entries.filter { !$0.isPinned }.count
            Text("This removes \(count) item\(count == 1 ? "" : "s"). Pinned items are kept.")
        }
    }
}
