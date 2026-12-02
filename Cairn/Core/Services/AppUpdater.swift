#if os(macOS)
import Combine
import Foundation
import Observation
import OSLog
import Sparkle

/// Mac-only updater. Sparkle checks the release feed named in
/// `Cairn/Support/Info-macOS.plist` and shows its own windows; nothing about the
/// user's data is sent, and every install is approved by the user.
@MainActor
@Observable
final class AppUpdater {
    /// False while a check is running, and always false when the updater is
    /// not started (see `isEnabledInThisBuild`).
    private(set) var canCheckForUpdates = false

    /// Sparkle's own preference, shared with its permission prompt.
    var automaticallyChecksForUpdates: Bool {
        didSet {
            guard updater.automaticallyChecksForUpdates != automaticallyChecksForUpdates else { return }
            updater.automaticallyChecksForUpdates = automaticallyChecksForUpdates
        }
    }

    @ObservationIgnored private let controller: SPUStandardUpdaterController
    @ObservationIgnored private var observers: Set<AnyCancellable> = []

    private var updater: SPUUpdater { controller.updater }

    init() {
        controller = SPUStandardUpdaterController(
            startingUpdater: false, updaterDelegate: nil, userDriverDelegate: nil
        )
        automaticallyChecksForUpdates = controller.updater.automaticallyChecksForUpdates

        guard Self.isEnabledInThisBuild else { return }
        do {
            try updater.start()
        } catch {
            // Updates stay unavailable; the app itself is unaffected.
            Logger(subsystem: "com.zhuangqh.cairn", category: "updater")
                .error("Updater failed to start: \(error.localizedDescription, privacy: .public)")
            return
        }
        updater.publisher(for: \.canCheckForUpdates)
            .sink { [weak self] in self?.canCheckForUpdates = $0 }
            .store(in: &observers)
        updater.publisher(for: \.automaticallyChecksForUpdates)
            .sink { [weak self] in self?.automaticallyChecksForUpdates = $0 }
            .store(in: &observers)
    }

    func checkForUpdates() {
        updater.checkForUpdates()
    }

    /// Debug builds never start the updater, so development runs, tests and
    /// screenshots neither prompt nor reach the network. A build without the
    /// feed's public key cannot verify updates and stays off as well.
    private static var isEnabledInThisBuild: Bool {
        #if DEBUG
        return false
        #else
        let key = Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String
        return key?.isEmpty == false
        #endif
    }
}
#endif
