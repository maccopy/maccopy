import AppKit
import SwiftUI

struct ExcludedAppsSection: View {
    @EnvironmentObject private var prefs: PreferencesManager
    @State private var newBundleIdentifier = ""
    @State private var showInvalidEntry = false

    var body: some View {
        Section {
            Text("Password managers and copies marked as concealed or transient are never saved. Copies made while one of these apps is in front are ignored too.")
                .font(.caption)
                .foregroundStyle(.secondary)

            if prefs.excludedAppBundleIdentifiers.isEmpty {
                Text("No excluded apps.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ForEach(prefs.excludedAppBundleIdentifiers, id: \.self) { bundleIdentifier in
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(Self.displayName(for: bundleIdentifier))
                            .font(.system(size: 12))
                        Text(bundleIdentifier)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        prefs.removeExcludedApp(bundleIdentifier)
                    } label: {
                        Image(systemName: "minus.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Remove \(bundleIdentifier)")
                }
            }

            HStack {
                TextField("Bundle ID, e.g. com.example.app", text: $newBundleIdentifier)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 12, design: .monospaced))
                    .onSubmit(addTypedBundleIdentifier)
                Button("Add", action: addTypedBundleIdentifier)
                    .disabled(newBundleIdentifier.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            if showInvalidEntry {
                Text("Enter a valid bundle ID that is not already in the list.")
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            HStack {
                Menu("Add Running App") {
                    ForEach(Self.runningAppCandidates(excluding: prefs.excludedAppBundleIdentifiers), id: \.bundleIdentifier) { app in
                        Button(app.name) { prefs.addExcludedApp(app.bundleIdentifier) }
                    }
                }
                .fixedSize()
                Spacer()
                Button("Restore Defaults") { prefs.restoreDefaultExcludedApps() }
                    .controlSize(.small)
            }
        } header: {
            Text("Excluded apps")
        }
    }

    private func addTypedBundleIdentifier() {
        if prefs.addExcludedApp(newBundleIdentifier) {
            newBundleIdentifier = ""
            showInvalidEntry = false
        } else {
            showInvalidEntry = true
        }
    }

    private struct RunningAppCandidate {
        let name: String
        let bundleIdentifier: String
    }

    private static func runningAppCandidates(excluding excluded: [String]) -> [RunningAppCandidate] {
        let excludedLowercased = Set(excluded.map { $0.lowercased() })
        let ownBundleIdentifier = Bundle.main.bundleIdentifier?.lowercased()
        var seen = Set<String>()
        return NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap { app -> RunningAppCandidate? in
                guard let bundleIdentifier = app.bundleIdentifier else { return nil }
                let key = bundleIdentifier.lowercased()
                guard key != ownBundleIdentifier,
                    !excludedLowercased.contains(key),
                    seen.insert(key).inserted
                else { return nil }
                return RunningAppCandidate(name: app.localizedName ?? bundleIdentifier, bundleIdentifier: bundleIdentifier)
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private static func displayName(for bundleIdentifier: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) else {
            return bundleIdentifier
        }
        let name = FileManager.default.displayName(atPath: url.path)
        return name.hasSuffix(".app") ? String(name.dropLast(4)) : name
    }
}
