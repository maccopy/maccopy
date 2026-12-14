import Foundation

enum LaunchAtLogin {
    static let agentLabel = "com.maccopy.maccopy"

    static var agentPlistPath: String {
        "\(NSHomeDirectory())/Library/LaunchAgents/\(agentLabel).plist"
    }

    static func apply(enabled: Bool) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        process.arguments = enabled ? ["load", "-w", agentPlistPath] : ["unload", agentPlistPath]
        try? process.run()
    }
}
