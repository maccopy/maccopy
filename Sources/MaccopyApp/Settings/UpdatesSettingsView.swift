import SwiftUI

struct UpdatesSettingsView: View {
    @EnvironmentObject private var updater: SoftwareUpdater

    var body: some View {
        Form {
            Section {
                Toggle("Check for updates automatically", isOn: $updater.automaticallyChecksForUpdates)
                    .disabled(!updater.isActive)
                LabeledContent("Version", value: updater.currentVersion)
                if let message = updater.unavailableMessage {
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                        .fixedSize(horizontal: false, vertical: true)
                }
                LabeledContent("Updates") {
                    Button("Check Now…", action: updater.checkForUpdates)
                        .disabled(!updater.canCheckForUpdates)
                }
            } footer: {
                Text("Updates are verified with an EdDSA signature and only installed after you confirm.")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .formStyle(.grouped)
    }
}
