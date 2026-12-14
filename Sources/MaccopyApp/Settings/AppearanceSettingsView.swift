import MaccopyCore
import SwiftUI

struct AppearanceSettingsView: View {
    @EnvironmentObject private var preferences: PreferencesManager

    var body: some View {
        Form {
            Section {
                Picker("Theme", selection: $preferences.theme) {
                    ForEach(ThemePreference.allCases, id: \.self) { theme in
                        Text(theme.displayName).tag(theme)
                    }
                }
                .pickerStyle(.segmented)
                LabeledContent("Text size") {
                    HStack(spacing: 8) {
                        Text("A").font(.caption).accessibilityHidden(true)
                        Slider(value: $preferences.textSize, in: TextScale.supportedPointSizes, step: 1)
                            .frame(width: 160)
                            .accessibilityLabel("Text size")
                            .accessibilityValue("\(Int(preferences.textSize)) points")
                        Text("A").font(.title3).accessibilityHidden(true)
                    }
                }
                Picker("Rows", selection: $preferences.rowDensity) {
                    ForEach(RowDensityPreference.allCases, id: \.self) { density in
                        Text(density.displayName).tag(density)
                    }
                }
                .pickerStyle(.segmented)
                Toggle("Translucent background", isOn: $preferences.useGlassEffect)
            } footer: {
                Text("Accent color and light or dark mode follow System Settings unless you pick a theme here.")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Section("Rows show") {
                Toggle("Type icon", isOn: $preferences.showTypeIcon)
                Toggle("Time copied", isOn: $preferences.showTimestamps)
                Toggle("Character count", isOn: $preferences.showCharCount)
            }
            Section {
                Picker("Menu bar icon", selection: $preferences.statusBarIconStyle) {
                    ForEach(StatusBarIconStyle.allCases, id: \.self) { style in
                        Label(style.displayName, systemImage: style.symbolName).tag(style)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}
