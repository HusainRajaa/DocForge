import Foundation

/// Errors that can occur during document conversions and processing.
public enum DocForgeError: LocalizedError, Sendable {
    case unsupportedConversion(from: DocumentFormat, to: DocumentFormat)
    case fileNotFound(URL)
    case invalidDocument(String)
    case dependencyMissing(tool: String, instructions: String)
    case processExecutionFailed(exitCode: Int32, details: String)
    case executionTimeout(seconds: TimeInterval)
    case passwordRequired
    case invalidPassword
    case emptyDocument
    case cancelled
    case writeFailed(URL, underlying: String)
    case ocrRecognitionFailed(String)
    case custom(String)

    public var errorDescription: String? {
        switch self {
        case .unsupportedConversion(let from, let to):
            return "Conversion from \(from.displayName) to \(to.displayName) is not supported."
        case .fileNotFound(let url):
            return "File not found at: \(url.path)"
        case .invalidDocument(let details):
            return "Invalid or corrupted document: \(details)"
        case .dependencyMissing(let tool, let instructions):
            return "\(tool) is required for this operation. \(instructions)"
        case .processExecutionFailed(let code, let details):
            return "Engine process exited with code \(code): \(details)"
        case .executionTimeout(let seconds):
            return "Operation timed out after \(Int(seconds)) seconds."
        case .passwordRequired:
            return "The document is password-protected. Please provide a password."
        case .invalidPassword:
            return "The provided password is incorrect."
        case .emptyDocument:
            return "The document contains no pages or content."
        case .cancelled:
            return "Operation was cancelled by user."
        case .writeFailed(let url, let underlying):
            return "Failed to write file to \(url.lastPathComponent): \(underlying)"
        case .ocrRecognitionFailed(let details):
            return "OCR text recognition failed: \(details)"
        case .custom(let message):
            return message
        }
    }
}

/// Core protocol implemented by all conversion engines.
public protocol DocumentConverter: Sendable {
    var engineName: String { get }
    var supportedInputFormats: [DocumentFormat] { get }
    var supportedOutputFormats: [DocumentFormat] { get }

    func canConvert(from inputFormat: DocumentFormat, to outputFormat: DocumentFormat) -> Bool

    func convert(
        input: URL,
        output: URL,
        progressHandler: (@Sendable (Double) -> Void)?
    ) async throws -> URL
}

extension DocumentConverter {
    public func canConvert(from inputFormat: DocumentFormat, to outputFormat: DocumentFormat) -> Bool {
        return supportedInputFormats.contains(inputFormat) && supportedOutputFormats.contains(outputFormat)
    }
}

