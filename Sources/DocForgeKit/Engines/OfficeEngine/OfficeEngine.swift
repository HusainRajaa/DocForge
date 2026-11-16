import Foundation

public final class OfficeEngine: DocumentConverter, Sendable {
    public static let shared = OfficeEngine()

    public let engineName = "OfficeEngine"

    public let supportedInputFormats: [DocumentFormat] = [
        .docx, .doc, .odt, .rtf,
        .pptx, .ppt, .odp,
        .xlsx, .xls, .ods, .csv
    ]

    public let supportedOutputFormats: [DocumentFormat] = [
        .pdf, .docx, .odt, .rtf, .html, .txt, .csv, .xlsx
    ]

    public init() {}

    public func convert(
        input: URL,
        output: URL,
        progressHandler: (@Sendable (Double) -> Void)? = nil
    ) async throws -> URL {
        guard DocumentFormat.from(url: input) != nil,
              let outputFormat = DocumentFormat.from(url: output) else {
            throw DocForgeError.unsupportedConversion(from: .docx, to: .pdf)
        }

        progressHandler?(0.2)

        let tempOutDir = try TemporaryFileManager.shared.createSessionDirectory()
        defer {
            try? FileManager.default.removeItem(at: tempOutDir)
        }

        let convertedURL = try await LibreOfficeCLIWrapper.shared.convert(
            inputURL: input,
            targetFormat: outputFormat.fileExtension,
            outputDirectory: tempOutDir
        )

        progressHandler?(0.8)

        // Move to final destination
        if FileManager.default.fileExists(atPath: output.path) {
            try? FileManager.default.removeItem(at: output)
        }

        // Ensure parent directory exists
        let parentDir = output.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: parentDir, withIntermediateDirectories: true)

        try FileManager.default.moveItem(at: convertedURL, to: output)

        progressHandler?(1.0)
        return output
    }
}

