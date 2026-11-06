import Foundation

/// Persistent record of a completed conversion or document operation.
public struct HistoryItem: Identifiable, Codable, Sendable {
    public let id: UUID
    public let toolName: String
    public let inputFileName: String
    public let inputFileURL: URL
    public let outputFileName: String
    public let outputFileURL: URL
    public let timestamp: Date
    public let fileSizeBytes: Int64

    public init(
        id: UUID = UUID(),
        toolName: String,
        inputFileName: String,
        inputFileURL: URL,
        outputFileName: String,
        outputFileURL: URL,
        timestamp: Date = Date(),
        fileSizeBytes: Int64 = 0
    ) {
        self.id = id
        self.toolName = toolName
        self.inputFileName = inputFileName
        self.inputFileURL = inputFileURL
        self.outputFileName = outputFileName
        self.outputFileURL = outputFileURL
        self.timestamp = timestamp
        self.fileSizeBytes = fileSizeBytes
    }

    public var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: fileSizeBytes, countStyle: .file)
    }

    public var formattedTime: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: timestamp, relativeTo: Date())
    }
}

