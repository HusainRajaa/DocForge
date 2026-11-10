import Foundation

/// Manages temporary directories and files safely for DocForge conversions.
public final class TemporaryFileManager: @unchecked Sendable {
    public static let shared = TemporaryFileManager()

    private let baseDirectory: URL

    private init() {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("DocForge", isDirectory: true)
        self.baseDirectory = tempDir
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }

    /// Creates a dedicated unique session directory.
    public func createSessionDirectory() throws -> URL {
        let sessionID = UUID().uuidString
        let sessionDir = baseDirectory.appendingPathComponent(sessionID, isDirectory: true)
        try FileManager.default.createDirectory(at: sessionDir, withIntermediateDirectories: true)
        return sessionDir
    }

    /// Creates a temporary file URL with given file extension.
    public func temporaryFileURL(prefix: String = "docforge", extension ext: String) -> URL {
        let filename = "\(prefix)_\(UUID().uuidString.prefix(8)).\(ext)"
        return baseDirectory.appendingPathComponent(filename)
    }

    /// Cleans up all DocForge temporary files.
    public func cleanupAll() {
        try? FileManager.default.removeItem(at: baseDirectory)
        try? FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
    }

    /// Cleans up a specific temporary directory or file.
    public func cleanup(url: URL) {
        if url.path.hasPrefix(baseDirectory.path) || url.path.hasPrefix(FileManager.default.temporaryDirectory.path) {
            try? FileManager.default.removeItem(at: url)
        }
    }
}

