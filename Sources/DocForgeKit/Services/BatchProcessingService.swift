import Foundation
import PDFKit

public enum BatchOperationType: Sendable, Identifiable {
    case convertTo(DocumentFormat)
    case compressPDF(PDFCompressionLevel)
    case extractText
    case ocrText
    case imagesToSinglePDF(ImageToPDFOptions)

    public var id: String {
        switch self {
        case .convertTo(let fmt): return "convert_\(fmt.rawValue)"
        case .compressPDF(let level): return "compress_\(level.rawValue)"
        case .extractText: return "extract_text"
        case .ocrText: return "ocr_text"
        case .imagesToSinglePDF: return "images_to_single_pdf"
        }
    }

    public var title: String {
        switch self {
        case .convertTo(let fmt): return "Convert to \(fmt.displayName)"
        case .compressPDF(let level): return "Compress PDF (\(level.rawValue))"
        case .extractText: return "Extract Text"
        case .ocrText: return "OCR Text"
        case .imagesToSinglePDF: return "Combine into Single PDF"
        }
    }
}

public struct BatchItem: Identifiable, Sendable {
    public let id: UUID
    public let inputFile: DocumentFile
    public var status: ProcessingStatus
    public var outputURL: URL?
    public var errorMessage: String?

    public init(
        id: UUID = UUID(),
        inputFile: DocumentFile,
        status: ProcessingStatus = .idle,
        outputURL: URL? = nil,
        errorMessage: String? = nil
    ) {
        self.id = id
        self.inputFile = inputFile
        self.status = status
        self.outputURL = outputURL
        self.errorMessage = errorMessage
    }
}

public final class BatchProcessingService: @unchecked Sendable {
    public static let shared = BatchProcessingService()

    private var currentTask: Task<Void, Never>?

    public init() {}

    /// Executes batch operation on provided items.
    public func runBatch(
        items: [BatchItem],
        operation: BatchOperationType,
        destinationDirectory: URL,
        onItemUpdate: @escaping @Sendable (UUID, ProcessingStatus, URL?, String?) -> Void,
        onComplete: @escaping @Sendable () -> Void
    ) {
        cancel()

        currentTask = Task {
            let maxConcurrent = SettingsService.shared.maxConcurrency
            try? FileManager.default.createDirectory(at: destinationDirectory, withIntermediateDirectories: true)

            // Special case: Multiple images to one single PDF
            if case .imagesToSinglePDF(let options) = operation {
                let imageURLs = items.map { $0.inputFile.url }
                let outputURL = FileManagerService.shared.nonConflictingURL(for: "Combined_Images.pdf", in: destinationDirectory)
                do {
                    for item in items {
                        onItemUpdate(item.id, .processing(progress: 0.5, message: "Combining..."), nil, nil)
                    }
                    try ImageToPDFBuilder.shared.buildPDF(imageURLs: imageURLs, options: options, outputURL: outputURL)
                    for item in items {
                        onItemUpdate(item.id, .completed(outputURLs: [outputURL]), outputURL, nil)
                    }
                } catch {
                    for item in items {
                        onItemUpdate(item.id, .failed(error: error.localizedDescription), nil, error.localizedDescription)
                    }
                }
                onComplete()
                return
            }

            // General concurrent execution
            await withTaskGroup(of: Void.self) { group in
                var activeCount = 0
                for item in items {
                    if Task.isCancelled { break }

                    if activeCount >= maxConcurrent {
                        await group.next()
                        activeCount -= 1
                    }

                    activeCount += 1
                    group.addTask {
                        await self.processSingleBatchItem(
                            item: item,
                            operation: operation,
                            destinationDirectory: destinationDirectory,
                            onItemUpdate: onItemUpdate
                        )
                    }
                }
                await group.waitForAll()
            }

            onComplete()
        }
    }

    private func processSingleBatchItem(
        item: BatchItem,
        operation: BatchOperationType,
        destinationDirectory: URL,
        onItemUpdate: @Sendable (UUID, ProcessingStatus, URL?, String?) -> Void
    ) async {
        if Task.isCancelled {
            onItemUpdate(item.id, .cancelled, nil, nil)
            return
        }

        onItemUpdate(item.id, .processing(progress: 0.2, message: "Processing..."), nil, nil)

        do {
            let inputURL = item.inputFile.url
            let baseName = inputURL.deletingPathExtension().lastPathComponent

            var resultURL: URL

            switch operation {
            case .convertTo(let targetFormat):
                resultURL = try await ConversionService.shared.convert(
                    inputURL: inputURL,
                    to: targetFormat,
                    destinationDirectory: destinationDirectory
                )

            case .compressPDF(let level):
                let targetFilename = "\(baseName)_compressed.pdf"
                resultURL = FileManagerService.shared.nonConflictingURL(for: targetFilename, in: destinationDirectory)
                guard let pdfDoc = PDFDocument(url: inputURL) else {
                    throw DocForgeError.invalidDocument("Could not open PDF.")
                }
                let compressed = try PDFCompressor.shared.compress(document: pdfDoc, level: level)
                guard compressed.write(to: resultURL) else {
                    throw DocForgeError.writeFailed(resultURL, underlying: "Failed to write compressed PDF.")
                }

            case .extractText:
                let targetFilename = "\(baseName)_extracted.txt"
                resultURL = FileManagerService.shared.nonConflictingURL(for: targetFilename, in: destinationDirectory)
                let text = try PDFEngine.shared.extractText(from: inputURL)
                try text.write(to: resultURL, atomically: true, encoding: .utf8)

            case .ocrText:
                let targetFilename = "\(baseName)_ocr.txt"
                resultURL = FileManagerService.shared.nonConflictingURL(for: targetFilename, in: destinationDirectory)
                _ = try await OCREngine.shared.convert(input: inputURL, output: resultURL)

            case .imagesToSinglePDF:
                return
            }

            onItemUpdate(item.id, .completed(outputURLs: [resultURL]), resultURL, nil)

        } catch {
            onItemUpdate(item.id, .failed(error: error.localizedDescription), nil, error.localizedDescription)
        }
    }

    /// Cancels active batch execution.
    public func cancel() {
        currentTask?.cancel()
        currentTask = nil
    }
}
