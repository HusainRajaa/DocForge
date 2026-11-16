import Foundation

/// Robust Swift wrapper around LibreOffice headless CLI.
public final class LibreOfficeCLIWrapper: Sendable {
    public static let shared = LibreOfficeCLIWrapper()

    public init() {}

    /// Runs a conversion using headless LibreOffice.
    ///
    /// - Parameters:
    ///   - inputURL: Source document URL.
    ///   - targetFormat: Target file extension (e.g. "pdf", "html", "txt", "docx", "csv").
    ///   - outputDirectory: Destination directory.
    ///   - timeoutSeconds: Maximum execution time before cancellation.
    /// - Returns: URL of the converted document.
    public func convert(
        inputURL: URL,
        targetFormat: String,
        outputDirectory: URL,
        timeoutSeconds: TimeInterval = 90
    ) async throws -> URL {
        guard let sofficePath = DependencyManager.shared.resolveLibreOfficePath() else {
            throw DocForgeError.dependencyMissing(
                tool: "LibreOffice",
                instructions: "Please install LibreOffice from https://www.libreoffice.org or via Homebrew (`brew install --cask libreoffice`) to enable Office document conversions."
            )
        }

        guard FileManager.default.fileExists(atPath: inputURL.path) else {
            throw DocForgeError.fileNotFound(inputURL)
        }

        // Create an isolated profile directory to prevent lockfile conflicts with open LibreOffice apps or concurrent jobs
        let profileDir = try TemporaryFileManager.shared.createSessionDirectory()
        defer {
            try? FileManager.default.removeItem(at: profileDir)
        }

        let profileURLString = "file://" + profileDir.path

        // Build Process
        let process = Process()
        process.executableURL = URL(fileURLWithPath: sofficePath)

        // Clean target format filter
        let formatArg: String
        let normalized = targetFormat.lowercased()
        if normalized == "txt" {
            formatArg = "txt:Text"
        } else if normalized == "csv" {
            formatArg = "csv"
        } else {
            formatArg = normalized
        }

        process.arguments = [
            "-env:UserInstallation=\(profileURLString)",
            "--headless",
            "--invisible",
            "--nologo",
            "--nodefault",
            "--nofirststartwizard",
            "--convert-to",
            formatArg,
            "--outdir",
            outputDirectory.path,
            inputURL.path
        ]

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        // Execute with timeout and cancellation support
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                do {
                    try process.run()

                    // Timeout watchdog
                    let watchdog = DispatchWorkItem {
                        if process.isRunning {
                            process.terminate()
                        }
                    }
                    DispatchQueue.global().asyncAfter(deadline: .now() + timeoutSeconds, execute: watchdog)

                    process.terminationHandler = { proc in
                        watchdog.cancel()
                        if proc.terminationStatus == 0 {
                            continuation.resume()
                        } else {
                            let errData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
                            let errString = String(data: errData, encoding: .utf8) ?? "Unknown error"
                            continuation.resume(throwing: DocForgeError.processExecutionFailed(
                                exitCode: proc.terminationStatus,
                                details: errString
                            ))
                        }
                    }
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        } onCancel: {
            if process.isRunning {
                process.terminate()
            }
        }

        // Expected output filename
        let baseName = inputURL.deletingPathExtension().lastPathComponent
        let expectedExt = targetFormat.components(separatedBy: ":").first ?? targetFormat
        let expectedURL = outputDirectory.appendingPathComponent("\(baseName).\(expectedExt)")

        if FileManager.default.fileExists(atPath: expectedURL.path) {
            try FileManagerService.shared.validateFile(at: expectedURL)
            return expectedURL
        }

        // Scan outdir for any file with the target extension matching baseName
        let contents = try? FileManager.default.contentsOfDirectory(at: outputDirectory, includingPropertiesForKeys: nil)
        if let match = contents?.first(where: { $0.pathExtension.lowercased() == expectedExt.lowercased() }) {
            return match
        }

        throw DocForgeError.invalidDocument("Conversion produced no output file.")
    }
}

