import Foundation

/// Status of an operation or conversion task.
public enum ProcessingStatus: Equatable, Sendable {
    case idle
    case queued
    case processing(progress: Double, message: String)
    case completed(outputURLs: [URL])
    case failed(error: String)
    case cancelled

    public var isProcessing: Bool {
        if case .processing = self { return true }
        if case .queued = self { return true }
        return false
    }

    public var isCompleted: Bool {
        if case .completed = self { return true }
        return false
    }

    public var isFailed: Bool {
        if case .failed = self { return true }
        return false
    }

    public var progress: Double {
        switch self {
        case .idle, .queued: return 0.0
        case .processing(let progress, _): return progress
        case .completed: return 1.0
        case .failed, .cancelled: return 0.0
        }
    }

    public var message: String {
        switch self {
        case .idle: return "Ready"
        case .queued: return "Queued..."
        case .processing(_, let msg): return msg
        case .completed: return "Completed"
        case .failed(let err): return "Failed: \(err)"
        case .cancelled: return "Cancelled"
        }
    }
}

/// Generic task representation for single or batch conversions.
public struct ConversionTask: Identifiable, Sendable {
    public let id: UUID
    public let title: String
    public let inputURL: URL
    public let targetFormat: DocumentFormat?
    public var status: ProcessingStatus
    public let createdAt: Date
    public var completedAt: Date?
    public var outputURLs: [URL]

    public init(
        id: UUID = UUID(),
        title: String,
        inputURL: URL,
        targetFormat: DocumentFormat? = nil,
        status: ProcessingStatus = .idle,
        createdAt: Date = Date(),
        completedAt: Date? = nil,
        outputURLs: [URL] = []
    ) {
        self.id = id
        self.title = title
        self.inputURL = inputURL
        self.targetFormat = targetFormat
        self.status = status
        self.createdAt = createdAt
        self.completedAt = completedAt
        self.outputURLs = outputURLs
    }
}

