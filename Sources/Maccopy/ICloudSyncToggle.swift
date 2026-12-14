import SwiftUI

struct ICloudSyncToggle: View {
    @ObservedObject var prefs: PreferencesManager
    var font: Font = .body
    @State private var showConfirmation = false

    static let warning =
        "Your text history, including passwords or anything else you copy, is stored unencrypted in iCloud Drive (~/iCloud Drive/Maccopy/history.json). Apple's servers and every device signed in to your iCloud account receive a copy."

    private var syncBinding: Binding<Bool> {
        Binding(
            get: { prefs.iCloudSyncEnabled },
            set: { wantsSync in
                if wantsSync {
                    showConfirmation = true
                } else {
                    prefs.iCloudSyncEnabled = false
                }
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle("Sync text history to iCloud Drive", isOn: syncBinding)
                .font(font)
            Label {
                Text(Self.warning)
            } icon: {
                Image(systemName: "exclamationmark.triangle.fill")
                    .accessibilityHidden(true)
            }
            .font(.caption)
            .foregroundStyle(prefs.iCloudSyncEnabled ? Color.orange : Color.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .confirmationDialog(
            "Sync unencrypted history to iCloud?",
            isPresented: $showConfirmation,
            titleVisibility: .visible
        ) {
            Button("Sync Without Encryption") { prefs.iCloudSyncEnabled = true }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(Self.warning)
        }
    }
}
