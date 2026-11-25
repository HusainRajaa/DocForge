import SwiftUI
import PDFKit
import DocForgeKit

@MainActor
public final class PDFViewModel: ObservableObject {
    @Published public var selectedFiles: [DocumentFile] = []
    @Published public var status: ProcessingStatus = .idle
    @Published public var outputURL: URL?

    // Merge State
    @Published public var customMergedName: String = "Merged_Document.pdf"

    // Split State
    @Published public var splitModeString: String = "all" // "all", "ranges", "everyN"
    @Published public var splitRangeText: String = "1-3, 5"
    @Published public var splitChunkSize: Int = 2
    @Published public var generatedSplitFiles: [URL] = []

    // Compress State
    @Published public var compressionLevel: PDFCompressionLevel = .medium
    @Published public var originalFileSize: Int64 = 0
    @Published public var compressedFileSize: Int64 = 0

    // Watermark State
    @Published public var watermarkText: String = "CONFIDENTIAL"
    @Published public var watermarkOpacity: Double = 0.25
    @Published public var watermarkFontSize: Double = 48
    @Published public var watermarkRotation: Double = 45
    @Published public var addPageNumbers: Bool = true
    @Published public var pageNumberPosition: PDFPageNumberOptions.Position = .bottomCenter

    // Security State
    @Published public var passwordInput: String = ""
    @Published public var isDocumentLocked: Bool = false

    // Metadata State
    @Published public var metaTitle: String = ""
    @Published public var metaAuthor: String = ""
    @Published public var metaSubject: String = ""
    @Published public var metaKeywords: String = ""

    // Compare State
    @Published public var compareDocA: URL?
    @Published public var compareDocB: URL?
    @Published public var comparisonResult: PDFComparisonResult?

    public init() {}

    public func addFiles(_ urls: [URL]) {
        for url in urls where url.pathExtension.lowercased() == "pdf" {
            let doc = PDFDocument(url: url)
            selectedFiles.append(DocumentFile(url: url, pageCount: doc?.pageCount))
        }
        if let first = selectedFiles.first {
            originalFileSize = first.fileSize
            checkSecurity(url: first.url)
            loadMetadata(url: first.url)
        }
    }

    public func removeFile(at index: Int) {
        guard index >= 0 && index < selectedFiles.count else { return }
        selectedFiles.remove(at: index)
    }

    public func moveFile(from source: Int, to destination: Int) {
        guard source < selectedFiles.count && destination <= selectedFiles.count else { return }
        let item = selectedFiles.remove(at: source)
        let target = destination > source ? destination - 1 : destination
        selectedFiles.insert(item, at: target)
    }

    // MARK: - Actions

    public func executeMerge() {
        guard !selectedFiles.isEmpty else { return }
        status = .processing(progress: 0.1, message: "Merging PDF documents...")

        let urls = selectedFiles.map { $0.url }
        let outDir = SettingsService.shared.defaultOutputDirectory
        let filename = customMergedName.isEmpty ? "Merged.pdf" : customMergedName
        let targetURL = FileManagerService.shared.nonConflictingURL(for: filename, in: outDir)

        Task {
            do {
                try PDFEngine.shared.merge(urls: urls, outputURL: targetURL) { prog in
                    Task { @MainActor in
                        self.status = .processing(progress: prog, message: "Merging pages (\(prog.formattedPercent))...")
                    }
                }
                HistoryService.shared.record(toolName: "Merge PDF", inputURL: urls[0], outputURL: targetURL)
                outputURL = targetURL
                status = .completed(outputURLs: [targetURL])
            } catch {
                status = .failed(error: error.localizedDescription)
            }
        }
    }

    public func executeSplit() {
        guard let first = selectedFiles.first else { return }
        status = .processing(progress: 0.2, message: "Splitting PDF...")

        let mode: PDFSplitMode
        switch splitModeString {
        case "ranges":
            mode = .ranges(splitRangeText)
        case "everyN":
            mode = .everyNPages(splitChunkSize)
        default:
            mode = .allPages
        }

        let outDir = SettingsService.shared.defaultOutputDirectory

        Task {
            do {
                let parts = try PDFEngine.shared.split(inputURL: first.url, mode: mode, outputDirectory: outDir)
                generatedSplitFiles = parts
                if let firstPart = parts.first {
                    HistoryService.shared.record(toolName: "Split PDF", inputURL: first.url, outputURL: firstPart)
                    outputURL = firstPart
                }
                status = .completed(outputURLs: parts)
            } catch {
                status = .failed(error: error.localizedDescription)
            }
        }
    }

    public func executeCompress() {
        guard let first = selectedFiles.first else { return }
        status = .processing(progress: 0.1, message: "Compressing PDF...")

        let outDir = SettingsService.shared.defaultOutputDirectory
        let baseName = first.url.deletingPathExtension().lastPathComponent
        let targetURL = FileManagerService.shared.nonConflictingURL(for: "\(baseName)_compressed.pdf", in: outDir)

        Task {
            do {
                guard let doc = PDFDocument(url: first.url) else {
                    throw DocForgeError.invalidDocument("Could not read PDF")
                }
                let compressed = try PDFCompressor.shared.compress(document: doc, level: compressionLevel) { prog in
                    Task { @MainActor in
                        self.status = .processing(progress: prog, message: "Compressing pages (\(prog.formattedPercent))...")
                    }
                }
                guard compressed.write(to: targetURL) else {
                    throw DocForgeError.writeFailed(targetURL, underlying: "Unable to write compressed PDF.")
                }
                if let attrs = try? FileManager.default.attributesOfItem(atPath: targetURL.path),
                   let size = attrs[.size] as? Int64 {
                    compressedFileSize = size
                }
                HistoryService.shared.record(toolName: "Compress PDF", inputURL: first.url, outputURL: targetURL)
                outputURL = targetURL
                status = .completed(outputURLs: [targetURL])
            } catch {
                status = .failed(error: error.localizedDescription)
            }
        }
    }

    public func executeWatermark() {
        guard let first = selectedFiles.first else { return }
        status = .processing(progress: 0.2, message: "Applying watermark & numbering...")

        let outDir = SettingsService.shared.defaultOutputDirectory
        let baseName = first.url.deletingPathExtension().lastPathComponent
        let targetURL = FileManagerService.shared.nonConflictingURL(for: "\(baseName)_watermarked.pdf", in: outDir)

        Task {
            do {
                guard let doc = PDFDocument(url: first.url) else {
                    throw DocForgeError.invalidDocument("Could not open PDF.")
                }
                var processed = PDFWatermarker.shared.applyTextWatermark(
                    to: doc,
                    text: watermarkText,
                    fontSize: CGFloat(watermarkFontSize),
                    opacity: CGFloat(watermarkOpacity),
                    rotationDegrees: CGFloat(watermarkRotation)
                )

                if addPageNumbers {
                    processed = PDFWatermarker.shared.applyPageNumbers(
                        to: processed,
                        options: PDFPageNumberOptions(position: pageNumberPosition)
                    )
                }

                guard processed.write(to: targetURL) else {
                    throw DocForgeError.writeFailed(targetURL, underlying: "Unable to write watermarked PDF.")
                }

                HistoryService.shared.record(toolName: "Watermark PDF", inputURL: first.url, outputURL: targetURL)
                outputURL = targetURL
                status = .completed(outputURLs: [targetURL])
            } catch {
                status = .failed(error: error.localizedDescription)
            }
        }
    }

    public func executeProtect() {
        guard let first = selectedFiles.first, !passwordInput.isEmpty else { return }
        status = .processing(progress: 0.2, message: "Encrypting PDF with password...")

        let outDir = SettingsService.shared.defaultOutputDirectory
        let baseName = first.url.deletingPathExtension().lastPathComponent
        let targetURL = FileManagerService.shared.nonConflictingURL(for: "\(baseName)_protected.pdf", in: outDir)

        Task {
            do {
                guard let doc = PDFDocument(url: first.url) else {
                    throw DocForgeError.invalidDocument("Could not read PDF")
                }
                try PDFSecurity.shared.protect(document: doc, userPassword: passwordInput, outputURL: targetURL)
                HistoryService.shared.record(toolName: "Protect PDF", inputURL: first.url, outputURL: targetURL)
                outputURL = targetURL
                status = .completed(outputURLs: [targetURL])
            } catch {
                status = .failed(error: error.localizedDescription)
            }
        }
    }

    public func executeUnlock() {
        guard let first = selectedFiles.first, !passwordInput.isEmpty else { return }
        status = .processing(progress: 0.2, message: "Unlocking PDF...")

        let outDir = SettingsService.shared.defaultOutputDirectory
        let baseName = first.url.deletingPathExtension().lastPathComponent
        let targetURL = FileManagerService.shared.nonConflictingURL(for: "\(baseName)_unlocked.pdf", in: outDir)

        Task {
            do {
                try PDFSecurity.shared.unlock(inputURL: first.url, password: passwordInput, outputURL: targetURL)
                HistoryService.shared.record(toolName: "Unlock PDF", inputURL: first.url, outputURL: targetURL)
                outputURL = targetURL
                status = .completed(outputURLs: [targetURL])
            } catch {
                status = .failed(error: error.localizedDescription)
            }
        }
    }

    public func executeSaveMetadata() {
        guard let first = selectedFiles.first else { return }
        status = .processing(progress: 0.2, message: "Updating metadata...")

        let outDir = SettingsService.shared.defaultOutputDirectory
        let baseName = first.url.deletingPathExtension().lastPathComponent
        let targetURL = FileManagerService.shared.nonConflictingURL(for: "\(baseName)_meta.pdf", in: outDir)

        Task {
            do {
                let options = PDFMetadataOptions(
                    title: metaTitle,
                    author: metaAuthor,
                    subject: metaSubject,
                    keywords: metaKeywords.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }
                )
                try PDFEngine.shared.updateMetadata(in: first.url, options: options, outputURL: targetURL)
                HistoryService.shared.record(toolName: "Edit Metadata", inputURL: first.url, outputURL: targetURL)
                outputURL = targetURL
                status = .completed(outputURLs: [targetURL])
            } catch {
                status = .failed(error: error.localizedDescription)
            }
        }
    }

    public func executeCompare() {
        guard let docA = compareDocA, let docB = compareDocB else { return }
        status = .processing(progress: 0.3, message: "Comparing documents...")

        Task {
            do {
                let result = try PDFComparator.shared.compare(documentAURL: docA, documentBURL: docB)
                comparisonResult = result
                status = .completed(outputURLs: [docA, docB])
            } catch {
                status = .failed(error: error.localizedDescription)
            }
        }
    }

    private func checkSecurity(url: URL) {
        isDocumentLocked = PDFSecurity.shared.isProtected(url: url)
    }

    private func loadMetadata(url: URL) {
        guard let doc = PDFDocument(url: url), let attrs = doc.documentAttributes else { return }
        metaTitle = attrs[PDFDocumentAttribute.titleAttribute] as? String ?? ""
        metaAuthor = attrs[PDFDocumentAttribute.authorAttribute] as? String ?? ""
        metaSubject = attrs[PDFDocumentAttribute.subjectAttribute] as? String ?? ""
        if let kw = attrs[PDFDocumentAttribute.keywordsAttribute] as? [String] {
            metaKeywords = kw.joined(separator: ", ")
        }
    }
}

