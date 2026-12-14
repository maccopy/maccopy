import Foundation
@testable import MaccopyApp

@MainActor
struct TestEnvironment {
    let suiteName: String
    let defaults: UserDefaults
    let root: URL
    let preferences: PreferencesManager

    init(configure: (UserDefaults) -> Void = { _ in }) throws {
        suiteName = "MaccopyAppTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else { throw MissingDefaultsSuite() }
        self.defaults = defaults
        configure(defaults)
        root = FileManager.default.temporaryDirectory.appendingPathComponent(suiteName, isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        preferences = PreferencesManager(defaults: defaults)
    }

    var supportDirectory: URL { root.appendingPathComponent("Support", isDirectory: true) }
    var iCloudDirectory: URL { root.appendingPathComponent("iCloud/Maccopy", isDirectory: true) }

    func makeStore() -> ClipboardStore {
        ClipboardStore(preferences: preferences, supportDirectory: supportDirectory, iCloudSyncDirectory: iCloudDirectory)
    }

    func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        try? FileManager.default.removeItem(at: root)
    }
}

struct MissingDefaultsSuite: Error {}
