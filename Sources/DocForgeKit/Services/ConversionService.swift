import Foundation

/// Primary conversion service that orchestrates all document conversions.
public final class ConversionService: Sendable {
    public static let shared = ConversionService()

    private init() {}

    /// Converts a document at inputURL to the requested targetFormat.
    ///
    /// - Parameters:
    ///   - inputURL: Source file.
    ///   - targetFormat: Target document format.
    ///   - destinationDirectory: Optional destination folder. Defaults to Settings default.
    ///   - customOutputName: Optional custom filename.
    ///   - progressHandler: Progress callback (0.0 to 1.0).
    /// - Returns: URL of the created file.
    public func convert(
        inputURL: URL,
        to targetFormat: DocumentFormat,
        destinationDirectory: URL? = nil,
        customOutputName: String? = nil,
        progressHandler: (@Sendable (Double) -> Void)? = nil
    ) async throws -> URL {
        try FileManagerService.shared.validateFile(at: inputURL)

        guard let sourceFormat = DocumentFormat.from(url: inputURL) else {
            throw DocForgeError.unsupportedConversion(from: .pdf, to: targetFormat)
        }

        guard let engine = ConversionRegistry.shared.findConverter(from: sourceFormat, to: targetFormat) else {
            throw DocForgeError.unsupportedConversion(from: sourceFormat, to: targetFormat)
        }

        let outDir = destinationDirectory ?? SettingsService.shared.defaultOutputDirectory
        try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

        let targetFilename: String
        if let custom = customOutputName, !custom.isEmpty {
            targetFilename = custom.hasSuffix(".\(targetFormat.fileExtension)") ? custom : "\(custom).\(targetFormat.fileExtension)"
        } else {
            let baseName = inputURL.deletingPathExtension().lastPathComponent
            targetFilename = "\(baseName).\(targetFormat.fileExtension)"
        }

        let finalOutputURL = FileManagerService.shared.nonConflictingURL(for: targetFilename, in: outDir)

        // Run engine conversion
        let resultURL = try await engine.convert(
            input: inputURL,
            output: finalOutputURL,
            progressHandler: progressHandler
        )

        try FileManagerService.shared.validateFile(at: resultURL)

        // Record history
        HistoryService.shared.record(
            toolName: "Convert to \(targetFormat.displayName)",
            inputURL: inputURL,
            outputURL: resultURL
        )

        return resultURL
    }
}

