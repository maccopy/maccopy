import SwiftUI

enum SetupStep: Int, CaseIterable {
    case welcome
    case permissions
    case done

    var title: String {
        switch self {
        case .welcome: return "Welcome"
        case .permissions: return "Permissions"
        case .done: return "Ready"
        }
    }
}

struct SetupWizardView: View {
    let dismiss: () -> Void

    @EnvironmentObject private var preferences: PreferencesManager
    @State private var step: SetupStep

    init(dismiss: @escaping () -> Void, initialStep: SetupStep = .welcome) {
        self.dismiss = dismiss
        _step = State(initialValue: initialStep)
    }

    var body: some View {
        VStack(spacing: 0) {
            SetupProgress(current: step)
                .padding(.top, 20)
            Spacer(minLength: 12)
            content
                .padding(.horizontal, 44)
                .id(step)
                .transition(.opacity)
            Spacer(minLength: 12)
            navigation
                .padding(.horizontal, 28)
                .padding(.bottom, 24)
        }
        .frame(width: SetupWizardWindowController.contentSize.width, height: SetupWizardWindowController.contentSize.height)
    }

    @ViewBuilder
    private var content: some View {
        switch step {
        case .welcome:
            SetupHeadline(
                symbol: "doc.on.clipboard",
                title: "Welcome to Maccopy",
                message: "Maccopy keeps what you copy, text, images and files, one shortcut away in the menu bar. History stays on this Mac."
            )
        case .permissions:
            VStack(spacing: 18) {
                SetupHeadline(
                    symbol: "lock.shield",
                    title: "Two permissions",
                    message: "macOS asks before an app can paste for you or listen for a shortcut. You can change both later in System Settings."
                )
                VStack(spacing: 14) {
                    ForEach(AppPermission.allCases, id: \.self) { permission in
                        PermissionStatusRow(permission: permission)
                    }
                }
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.08)))
            }
        case .done:
            VStack(spacing: 18) {
                SetupHeadline(
                    symbol: "checkmark.circle",
                    title: "You're set",
                    message: "Press \(preferences.hotkey.displayString) or click the menu bar icon to open your history."
                )
                Toggle("Open Maccopy at login", isOn: $preferences.launchAtLogin)
                    .toggleStyle(.switch)
            }
        }
    }

    private var navigation: some View {
        HStack {
            if step != .welcome {
                Button("Back") { go(by: -1) }
            }
            Spacer()
            if step == .permissions {
                Button("Skip for Now") { go(by: 1) }
            }
            Button(step == .done ? "Start Using Maccopy" : "Continue") {
                if step == .done {
                    preferences.hasCompletedSetup = true
                    dismiss()
                } else {
                    go(by: 1)
                }
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
        }
        .controlSize(.large)
    }

    private func go(by delta: Int) {
        withAnimation(.easeInOut(duration: 0.2)) {
            step = SetupStep(rawValue: step.rawValue + delta) ?? step
        }
    }
}

private struct SetupHeadline: View {
    let symbol: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)
            Text(title)
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text(message)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct SetupProgress: View {
    let current: SetupStep

    var body: some View {
        HStack(spacing: 6) {
            ForEach(SetupStep.allCases, id: \.self) { step in
                Capsule()
                    .fill(step.rawValue <= current.rawValue ? Color.accentColor : Color.secondary.opacity(0.25))
                    .frame(width: step == current ? 22 : 8, height: 8)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(current.rawValue + 1) of \(SetupStep.allCases.count), \(current.title)")
    }
}
