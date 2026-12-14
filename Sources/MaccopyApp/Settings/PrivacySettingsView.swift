import SwiftUI

struct PrivacySettingsView: View {
    @EnvironmentObject private var preferences: PreferencesManager

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $preferences.linkPreviewsEnabled) {
                    Text("Show link previews")
                    Text("Fetches the title and icon from the copied site. Only public https links without query strings are fetched.")
                }
            }
            ExcludedAppsSection()
            Section("Permissions") {
                ForEach(AppPermission.allCases, id: \.self) { permission in
                    PermissionStatusRow(permission: permission)
                }
            }
        }
        .formStyle(.grouped)
    }
}
