import AppKit
import MaccopyCore
import Sparkle

@MainActor
final class SoftwareUpdater: NSObject, ObservableObject {
    static let shared = SoftwareUpdater()

    let availability: UpdateAvailability
    let currentVersion: String

    @Published private(set) var canCheckForUpdates = false
    @Published private(set) var startupError: String?
    @Published var automaticallyChecksForUpdates = false {
        didSet {
            guard let updater = controller?.updater,
                  updater.automaticallyChecksForUpdates != automaticallyChecksForUpdates
            else { return }
            updater.automaticallyChecksForUpdates = automaticallyChecksForUpdates
        }
    }

    private var controller: SPUStandardUpdaterController?
    private var canCheckObservation: NSKeyValueObservation?
    private var automaticChecksObservation: NSKeyValueObservation?

    private override init() {
        let info = Bundle.main.infoDictionary
        availability = UpdateConfiguration.availability(infoDictionary: info)
        currentVersion = AppVersion.display(infoDictionary: info)
        super.init()
    }

    var isActive: Bool { controller != nil }

    var unavailableMessage: String? {
        if case .disabled(let reason) = availability { return reason.message }
        if let startupError { return "Updates are unavailable: \(startupError)" }
        return nil
    }

    func start() {
        guard availability.isEnabled, controller == nil else {
            if case .disabled(let reason) = availability {
                NSLog("Maccopy: %@", reason.message)
            }
            return
        }
        let controller = SPUStandardUpdaterController(
            startingUpdater: false,
            updaterDelegate: nil,
            userDriverDelegate: self
        )
        let updater = controller.updater
        do {
            try updater.start()
        } catch {
            startupError = error.localizedDescription
            NSLog("Maccopy: updater failed to start: %@", error.localizedDescription)
            return
        }
        updater.automaticallyDownloadsUpdates = false
        self.controller = controller

        canCheckObservation = updater.observe(\.canCheckForUpdates, options: [.initial, .new]) { [weak self] updater, _ in
            let value = updater.canCheckForUpdates
            Task { @MainActor in self?.canCheckForUpdates = value }
        }
        automaticChecksObservation = updater.observe(\.automaticallyChecksForUpdates, options: [.initial, .new]) { [weak self] updater, _ in
            let value = updater.automaticallyChecksForUpdates
            Task { @MainActor in self?.automaticallyChecksForUpdates = value }
        }
    }

    func checkForUpdates() {
        guard let controller, canCheckForUpdates else { return }
        NSApp.activate(ignoringOtherApps: true)
        controller.checkForUpdates(nil)
    }
}

extension SoftwareUpdater: SPUStandardUserDriverDelegate {
    nonisolated var supportsGentleScheduledUpdateReminders: Bool { true }

    nonisolated func standardUserDriverShouldHandleShowingScheduledUpdate(
        _ update: SUAppcastItem,
        andInImmediateFocus immediateFocus: Bool
    ) -> Bool {
        true
    }

    nonisolated func standardUserDriverWillHandleShowingUpdate(
        _ handleShowingUpdate: Bool,
        forUpdate update: SUAppcastItem,
        state: SPUUserUpdateState
    ) {
        guard handleShowingUpdate else { return }
        Task { @MainActor in NSApp.activate(ignoringOtherApps: true) }
    }
}
