import AppKit
import SwiftUI

enum AppPermission: CaseIterable {
    case accessibility
    case inputMonitoring

    var title: String {
        switch self {
        case .accessibility: return "Accessibility"
        case .inputMonitoring: return "Input Monitoring"
        }
    }

    var purpose: String {
        switch self {
        case .accessibility: return "Pastes the item you pick into the app you were using."
        case .inputMonitoring: return "Lets the global shortcut open your history from any app."
        }
    }

    var symbolName: String {
        switch self {
        case .accessibility: return "accessibility"
        case .inputMonitoring: return "keyboard"
        }
    }

    var isGranted: Bool {
        switch self {
        case .accessibility: return PermissionRequester.accessibilityGranted
        case .inputMonitoring: return PermissionRequester.inputMonitoringGranted
        }
    }

    var settingsURL: URL? {
        switch self {
        case .accessibility:
            return URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
        case .inputMonitoring:
            return URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")
        }
    }

    func request() {
        switch self {
        case .accessibility: PermissionRequester.requestAccessibility()
        case .inputMonitoring: PermissionRequester.requestInputMonitoring()
        }
    }

    func openSystemSettings() {
        guard let settingsURL else { return }
        NSWorkspace.shared.open(settingsURL)
    }
}

struct PermissionStatusRow: View {
    let permission: AppPermission
    var showsPurpose = true

    @State private var isGranted = false
    private let timer = Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: permission.symbolName)
                .font(.title2)
                .foregroundStyle(.secondary)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(permission.title)
                    .font(.body.weight(.medium))
                if showsPurpose {
                    Text(permission.purpose)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Label(isGranted ? "Allowed" : "Not allowed yet", systemImage: isGranted ? "checkmark.circle.fill" : "circle")
                    .font(.callout)
                    .foregroundStyle(isGranted ? Color.green : Color.secondary)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 8)
            if isGranted {
                Button("Open Settings") { permission.openSystemSettings() }
                    .accessibilityLabel("Open \(permission.title) settings")
            } else {
                Button("Allow…") { permission.request() }
                    .accessibilityLabel("Allow \(permission.title)")
            }
        }
        .onReceive(timer) { _ in isGranted = permission.isGranted }
        .onAppear { isGranted = permission.isGranted }
    }
}
