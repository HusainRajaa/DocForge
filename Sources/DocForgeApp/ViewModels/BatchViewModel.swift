import SwiftUI
import DocForgeKit

@MainActor
public final class BatchViewModel: ObservableObject {
    @Published public var items: [BatchItem] = []
    @Published public var selectedOperation: String = "to_pdf"
    @Published public var destinationDirectory: URL = SettingsService.shared.defaultOutputDirectory
    @Published public var isRunning: Bool = false
    @Published public var overallProgress: Double = 0.0

    public init() {}

    public func addFiles(_ urls: [URL]) {
        for url in urls {
            let file = DocumentFile(url: url)
            items.append(BatchItem(inputFile: file))
        }
    }

    public func removeItem(at index: Int) {
        guard index >= 0 && index < items.count else { return }
        items.remove(at: index)
    }

    public func clearAll() {
        cancel()
        items.removeAll()
        overallProgress = 0.0
    }

    public func startBatch() {
        guard !items.isEmpty, !isRunning else { return }
        isRunning = true
        overallProgress = 0.0

        let operation: BatchOperationType
        switch selectedOperation {
        case "to_pdf":
            operation = .convertTo(.pdf)
        case "compress_pdf":
            operation = .compressPDF(.medium)
        case "extract_text":
            operation = .extractText
        case "ocr_text":
            operation = .ocrText
        case "combine_images":
            operation = .imagesToSinglePDF(ImageToPDFOptions(pageSize: .a4))
        default:
            operation = .convertTo(.pdf)
        }

        BatchProcessingService.shared.runBatch(
            items: items,
            operation: operation,
            destinationDirectory: destinationDirectory,
            onItemUpdate: { [weak self] itemID, status, outputURL, err in
                Task { @MainActor [weak self] in
                    guard let self = self else { return }
                    if let idx = self.items.firstIndex(where: { $0.id == itemID }) {
                        self.items[idx].status = status
                        self.items[idx].outputURL = outputURL
                        self.items[idx].errorMessage = err
                    }
                    let completed = self.items.filter { $0.status.isCompleted || $0.status.isFailed }.count
                    self.overallProgress = Double(completed) / Double(max(self.items.count, 1))
                }
            },
            onComplete: { [weak self] in
                Task { @MainActor [weak self] in
                    self?.isRunning = false
                    self?.overallProgress = 1.0
                }
            }
        )
    }

    public func cancel() {
        BatchProcessingService.shared.cancel()
        isRunning = false
    }

    public func retryFailed() {
        let failedItems = items.filter { $0.status.isFailed }
        guard !failedItems.isEmpty else { return }
        for (idx, item) in items.enumerated() where item.status.isFailed {
            items[idx].status = .idle
            items[idx].errorMessage = nil
        }
        startBatch()
    }
}

