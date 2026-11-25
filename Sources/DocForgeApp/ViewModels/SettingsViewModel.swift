import SwiftUI
import AppKit
import DocForgeKit

@MainActor
public final class SettingsViewModel: ObservableObject {
    @Published public var outputDirectory: URL = SettingsService.shared.defaultOutputDirectory
    @Published public var theme: AppTheme = SettingsService.shared.theme
    @Published public var maxConcurrency: Int = SettingsService.shared.maxConcurrency
    @Published public var libreOfficePath: String = DependencyManager.shared.resolveLibreOfficePath() ?? "Not Found"
    @Published public var libreOfficeVersion: String = DependencyManager.shared.getLibreOfficeVersion() ?? "Unavailable"
    @Published public var customPathText: String = DependencyManager.shared.customLibreOfficePath ?? ""
    @Published public var cacheCleanedMessage: String?

    public init() {}

    public func pickOutputDirectory() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            SettingsService.shared.defaultOutputDirectory = url
            outputDirectory = url
        }
    }

    public func updateTheme(_ newTheme: AppTheme) {
        theme = newTheme
        SettingsService.shared.theme = newTheme
    }

    public func updateConcurrency(_ val: Int) {
        maxConcurrency = val
        SettingsService.shared.maxConcurrency = val
    }

    public func saveCustomLibreOfficePath() {
        DependencyManager.shared.customLibreOfficePath = customPathText.isEmpty ? nil : customPathText
        libreOfficePath = DependencyManager.shared.resolveLibreOfficePath() ?? "Not Found"
        libreOfficeVersion = DependencyManager.shared.getLibreOfficeVersion() ?? "Unavailable"
    }

    public func cleanupCache() {
        TemporaryFileManager.shared.cleanupAll()
        cacheCleanedMessage = "Temporary caches cleared successfully."
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            self.cacheCleanedMessage = nil
        }
    }
}

