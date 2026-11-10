import Foundation
import AppKit

/// File handling service for revealing files in Finder, generating non-conflicting names, and safety checks.
public final class FileManagerService: Sendable {
    public static let shared = FileManagerService()

    private init() {}

    /// Generates a non-conflicting output URL in the given folder, appending (1), (2), etc. if needed.
    public func nonConflictingURL(for filename: String, in directory: URL) -> URL {
        let baseName = (filename as NSString).deletingPathExtension
        let ext = (filename as NSString).pathExtension

        var targetURL = directory.appendingPathComponent(filename)
        var counter = 1

        while FileManager.default.fileExists(atPath: targetURL.path) {
            let newName: String
            if ext.isEmpty {
                newName = "\(baseName) (\(counter))"
            } else {
                newName = "\(baseName) (\(counter)).\(ext)"
            }
            targetURL = directory.appendingPathComponent(newName)
            counter += 1
        }

        return targetURL
    }

    /// Selects a default destination directory (Downloads or Documents).
    public func defaultOutputDirectory() -> URL {
        if let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first {
            return downloads
        }
        return FileManager.default.temporaryDirectory
    }

    /// Reveals the file or directory in macOS Finder.
    @MainActor
    public func revealInFinder(url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    /// Opens the file with its default system viewer.
    @MainActor
    public func openFile(url: URL) {
        NSWorkspace.shared.open(url)
    }

    /// Validates that a file exists and is not empty.
    public func validateFile(at url: URL) throws {
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw DocForgeError.fileNotFound(url)
        }
        let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
        guard let size = attrs[.size] as? Int64, size > 0 else {
            throw DocForgeError.invalidDocument("The file is empty.")
        }
    }
}

