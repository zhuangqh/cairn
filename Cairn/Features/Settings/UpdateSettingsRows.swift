#if os(macOS)
import SwiftUI

/// Settings › About rows for the Mac updater: check now, and the daily check.
struct UpdateSettingsRows: View {
    /// Absent only where no app scene provides it, such as previews.
    @Environment(AppUpdater.self) private var updater: AppUpdater?

    var body: some View {
        if let updater {
            @Bindable var updater = updater
            Button {
                updater.checkForUpdates()
            } label: {
                SettingsRowLabel(
                    titleKey: "settings.about.checkForUpdates",
                    systemImage: "arrow.down.circle"
                )
            }
            .buttonStyle(.plain)
            .disabled(!updater.canCheckForUpdates)

            Toggle(isOn: $updater.automaticallyChecksForUpdates) {
                SettingsRowLabel(
                    titleKey: "settings.about.autoUpdateCheck",
                    systemImage: "arrow.triangle.2.circlepath"
                )
            }
        }
    }
}
#endif
