import Foundation

/// Service for persisting recent conversion history safely across concurrent operations.
public final class HistoryService: @unchecked Sendable {
    public static let shared = HistoryService()

    private let storageKey = "DocForge.ConversionHistory"
    private let maxItems = 50
    private let lock = NSLock()

    private init() {}

    /// Retrieves all recorded history items, newest first.
    public func getHistory() -> [HistoryItem] {
        lock.lock()
        defer { lock.unlock() }
        return loadItemsLocked()
    }

    private func loadItemsLocked() -> [HistoryItem] {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let items = try? JSONDecoder().decode([HistoryItem].self, from: data) else {
            return []
        }
        return items.sorted(by: { $0.timestamp > $1.timestamp })
    }

    /// Records a new completed operation safely without recursive queue deadlocks.
    public func record(
        toolName: String,
        inputURL: URL,
        outputURL: URL
    ) {
        let fileSize: Int64
        if let attrs = try? FileManager.default.attributesOfItem(atPath: outputURL.path),
           let size = attrs[.size] as? Int64 {
            fileSize = size
        } else {
            fileSize = 0
        }

        let newItem = HistoryItem(
            toolName: toolName,
            inputFileName: inputURL.lastPathComponent,
            inputFileURL: inputURL,
            outputFileName: outputURL.lastPathComponent,
            outputFileURL: outputURL,
            timestamp: Date(),
            fileSizeBytes: fileSize
        )

        lock.lock()
        defer { lock.unlock() }

        var items = loadItemsLocked()
        items.insert(newItem, at: 0)
        if items.count > maxItems {
            items = Array(items.prefix(maxItems))
        }

        if let encoded = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(encoded, forKey: storageKey)
        }
    }

    /// Clears all recorded history.
    public func clearHistory() {
        lock.lock()
        defer { lock.unlock() }
        UserDefaults.standard.removeObject(forKey: storageKey)
    }
}
