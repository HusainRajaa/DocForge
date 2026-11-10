import Foundation

/// Inspects system dependencies such as LibreOffice for local Office conversions.
public final class DependencyManager: @unchecked Sendable {
    public static let shared = DependencyManager()

    private let userDefaultsKey = "DocForge.CustomLibreOfficePath"
    private var cachedPath: String?
    private var cachedVersion: String?

    public init() {}

    /// Known paths where LibreOffice binary might be located.
    public static let candidatePaths = [
        "/Applications/LibreOffice.app/Contents/MacOS/soffice",
        NSHomeDirectory() + "/Applications/LibreOffice.app/Contents/MacOS/soffice",
        "/opt/homebrew/bin/soffice",
        "/opt/homebrew/bin/libreoffice",
        "/usr/local/bin/soffice",
        "/usr/local/bin/libreoffice"
    ]

    /// Returns custom user-set path if any.
    public var customLibreOfficePath: String? {
        get {
            UserDefaults.standard.string(forKey: userDefaultsKey)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: userDefaultsKey)
            cachedPath = nil
            cachedVersion = nil
        }
    }

    /// Resolves the executable path to LibreOffice `soffice`.
    public func resolveLibreOfficePath() -> String? {
        if let custom = customLibreOfficePath, !custom.isEmpty, FileManager.default.isExecutableFile(atPath: custom) {
            return custom
        }

        if let cached = cachedPath, FileManager.default.isExecutableFile(atPath: cached) {
            return cached
        }

        for path in DependencyManager.candidatePaths {
            if FileManager.default.isExecutableFile(atPath: path) {
                cachedPath = path
                return path
            }
        }

        // Check PATH
        if let pathFromWhich = findInPath(command: "soffice") ?? findInPath(command: "libreoffice") {
            cachedPath = pathFromWhich
            return pathFromWhich
        }

        return nil
    }

    /// Checks if LibreOffice is available.
    public var isLibreOfficeAvailable: Bool {
        return resolveLibreOfficePath() != nil
    }

    /// Retrieves LibreOffice version string.
    public func getLibreOfficeVersion() -> String? {
        if let cached = cachedVersion { return cached }
        guard let path = resolveLibreOfficePath() else { return nil }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = ["--version"]

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe

        do {
            try process.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            if let output = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines), !output.isEmpty {
                cachedVersion = output
                return output
            }
        } catch {
            return nil
        }
        return nil
    }

    private func findInPath(command: String) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/which")
        process.arguments = [command]

        let pipe = Pipe()
        process.standardOutput = pipe

        do {
            try process.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            if process.terminationStatus == 0,
               let path = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
               !path.isEmpty,
               FileManager.default.isExecutableFile(atPath: path) {
                return path
            }
        } catch {
            return nil
        }
        return nil
    }
}

