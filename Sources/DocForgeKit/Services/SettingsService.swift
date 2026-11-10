import Foundation

public enum AppTheme: String, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    public var id: String { rawValue }
}

public final class SettingsService: @unchecked Sendable {
    public static let shared = SettingsService()

    private let userDefaults = UserDefaults.standard

    private let kDefaultOutputDir = "DocForge.DefaultOutputDir"
    private let kTheme = "DocForge.AppTheme"
    private let kMaxConcurrency = "DocForge.MaxConcurrency"
    private let kDefaultCompression = "DocForge.DefaultCompression"
    private let kFavoriteTools = "DocForge.FavoriteTools"

    private init() {}

    public var defaultOutputDirectory: URL {
        get {
            if let path = userDefaults.string(forKey: kDefaultOutputDir), !path.isEmpty {
                return URL(fileURLWithPath: path)
            }
            return FileManagerService.shared.defaultOutputDirectory()
        }
        set {
            userDefaults.set(newValue.path, forKey: kDefaultOutputDir)
        }
    }

    public var theme: AppTheme {
        get {
            if let raw = userDefaults.string(forKey: kTheme), let theme = AppTheme(rawValue: raw) {
                return theme
            }
            return .system
        }
        set {
            userDefaults.set(newValue.rawValue, forKey: kTheme)
        }
    }

    public var maxConcurrency: Int {
        get {
            let val = userDefaults.integer(forKey: kMaxConcurrency)
            return val > 0 ? val : 4
        }
        set {
            userDefaults.set(max(1, min(newValue, 16)), forKey: kMaxConcurrency)
        }
    }

    public var favoriteToolIDs: Set<String> {
        get {
            if let array = userDefaults.stringArray(forKey: kFavoriteTools) {
                return Set(array)
            }
            // Defaults
            return ["pdf.merge", "pdf.compress", "image.toPdf", "ocr.text"]
        }
        set {
            userDefaults.set(Array(newValue), forKey: kFavoriteTools)
        }
    }

    public func toggleFavorite(toolID: String) {
        var current = favoriteToolIDs
        if current.contains(toolID) {
            current.remove(toolID)
        } else {
            current.insert(toolID)
        }
        favoriteToolIDs = current
    }

    public func isFavorite(toolID: String) -> Bool {
        return favoriteToolIDs.contains(toolID)
    }
}

