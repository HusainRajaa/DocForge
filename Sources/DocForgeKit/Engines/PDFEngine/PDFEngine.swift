import Foundation
import PDFKit
import AppKit

public final class PDFEngine: DocumentConverter, @unchecked Sendable {
    public static let shared = PDFEngine()

    public let engineName = "PDFEngine"
    public let supportedInputFormats: [DocumentFormat] = [.pdf]
    public let supportedOutputFormats: [DocumentFormat] = [.pdf, .png, .jpg, .jpeg, .tiff, .txt]

    public init() {}

    // MARK: - DocumentConverter Protocol

    public func convert(
        input: URL,
        output: URL,
        progressHandler: (@Sendable (Double) -> Void)? = nil
    ) async throws -> URL {
        guard let inputFormat = DocumentFormat.from(url: input),
              let outputFormat = DocumentFormat.from(url: output) else {
            throw DocForgeError.unsupportedConversion(from: .pdf, to: .pdf)
        }

        switch outputFormat {
        case .pdf:
            // Standard PDF pass-through or re-saving
            guard let doc = PDFDocument(url: input) else {
                throw DocForgeError.invalidDocument("Could not read PDF at \(input.lastPathComponent)")
            }
            guard doc.write(to: output) else {
                throw DocForgeError.writeFailed(output, underlying: "Unable to write PDF.")
            }
            progressHandler?(1.0)
            return output

        case .png, .jpg, .jpeg, .tiff:
            let images = try exportPagesToImages(from: input, format: outputFormat, dpi: 150, progressHandler: progressHandler)
            guard let firstImage = images.first else {
                throw DocForgeError.invalidDocument("PDF produced no images.")
            }
            // If output was a single file path, move the first page or return
            if FileManager.default.fileExists(atPath: output.path) {
                try? FileManager.default.removeItem(at: output)
            }
            try FileManager.default.moveItem(at: firstImage, to: output)
            return output

        case .txt:
            let text = try extractText(from: input)
            try text.write(to: output, atomically: true, encoding: .utf8)
            progressHandler?(1.0)
            return output

        default:
            throw DocForgeError.unsupportedConversion(from: inputFormat, to: outputFormat)
        }
    }

    // MARK: - Core PDF Operations

    /// Merges multiple PDF files in order into a single document.
    public func merge(
        urls: [URL],
        outputURL: URL,
        progressHandler: (@Sendable (Double) -> Void)? = nil
    ) throws {
        guard !urls.isEmpty else {
            throw DocForgeError.invalidDocument("No PDF files selected to merge.")
        }

        let mergedDoc = PDFDocument()
        var totalInputPages = 0
        var sourceDocs: [PDFDocument] = []

        for url in urls {
            guard let doc = PDFDocument(url: url) else {
                throw DocForgeError.invalidDocument("Could not load PDF: \(url.lastPathComponent)")
            }
            sourceDocs.append(doc)
            totalInputPages += doc.pageCount
        }

        guard totalInputPages > 0 else {
            throw DocForgeError.emptyDocument
        }

        var processedPages = 0
        for doc in sourceDocs {
            for i in 0..<doc.pageCount {
                if let page = doc.page(at: i) {
                    mergedDoc.insert(page, at: mergedDoc.pageCount)
                    processedPages += 1
                    progressHandler?(Double(processedPages) / Double(totalInputPages))
                }
            }
        }

        guard mergedDoc.write(to: outputURL) else {
            throw DocForgeError.writeFailed(outputURL, underlying: "Failed to save merged PDF.")
        }
    }

    /// Splits a PDF into multiple documents based on the specified split mode.
    public func split(
        inputURL: URL,
        mode: PDFSplitMode,
        outputDirectory: URL,
        progressHandler: (@Sendable (Double) -> Void)? = nil
    ) throws -> [URL] {
        guard let doc = PDFDocument(url: inputURL) else {
            throw DocForgeError.invalidDocument("Could not open PDF at \(inputURL.lastPathComponent)")
        }

        let baseName = inputURL.deletingPathExtension().lastPathComponent
        var generatedFiles: [URL] = []
        let totalPages = doc.pageCount
        guard totalPages > 0 else { throw DocForgeError.emptyDocument }

        switch mode {
        case .allPages:
            for i in 0..<totalPages {
                guard let page = doc.page(at: i) else { continue }
                let singlePageDoc = PDFDocument()
                singlePageDoc.insert(page, at: 0)

                let pageFilename = "\(baseName)_page_\(String(format: "%03d", i + 1)).pdf"
                let targetURL = outputDirectory.appendingPathComponent(pageFilename)
                if singlePageDoc.write(to: targetURL) {
                    generatedFiles.append(targetURL)
                }
                progressHandler?(Double(i + 1) / Double(totalPages))
            }

        case .ranges(let rangeString):
            let ranges = parsePageRanges(rangeString, maxPage: totalPages)
            for (idx, pageIndices) in ranges.enumerated() {
                let rangeDoc = PDFDocument()
                for pageIdx in pageIndices {
                    if let page = doc.page(at: pageIdx) {
                        rangeDoc.insert(page, at: rangeDoc.pageCount)
                    }
                }
                let partFilename = "\(baseName)_part_\(idx + 1).pdf"
                let targetURL = outputDirectory.appendingPathComponent(partFilename)
                if rangeDoc.write(to: targetURL) {
                    generatedFiles.append(targetURL)
                }
                progressHandler?(Double(idx + 1) / Double(ranges.count))
            }

        case .everyNPages(let n):
            let chunkSize = max(n, 1)
            var currentChunk = 0
            for startIdx in stride(from: 0, to: totalPages, by: chunkSize) {
                currentChunk += 1
                let chunkDoc = PDFDocument()
                let endIdx = min(startIdx + chunkSize, totalPages)
                for pageIdx in startIdx..<endIdx {
                    if let page = doc.page(at: pageIdx) {
                        chunkDoc.insert(page, at: chunkDoc.pageCount)
                    }
                }
                let chunkFilename = "\(baseName)_chunk_\(currentChunk).pdf"
                let targetURL = outputDirectory.appendingPathComponent(chunkFilename)
                if chunkDoc.write(to: targetURL) {
                    generatedFiles.append(targetURL)
                }
                progressHandler?(Double(endIdx) / Double(totalPages))
            }
        }

        return generatedFiles
    }

    /// Extracts selected pages to a new PDF.
    public func extractPages(
        from inputURL: URL,
        pageIndices: IndexSet,
        outputURL: URL
    ) throws {
        guard let doc = PDFDocument(url: inputURL) else {
            throw DocForgeError.invalidDocument("Could not load PDF.")
        }

        let newDoc = PDFDocument()
        for idx in pageIndices {
            if let page = doc.page(at: idx) {
                newDoc.insert(page, at: newDoc.pageCount)
            }
        }

        guard newDoc.pageCount > 0 else {
            throw DocForgeError.invalidDocument("No valid pages were selected.")
        }

        guard newDoc.write(to: outputURL) else {
            throw DocForgeError.writeFailed(outputURL, underlying: "Failed to write extracted PDF.")
        }
    }

    /// Renders and exports PDF pages as individual images (PNG, JPEG, or TIFF).
    public func exportPagesToImages(
        from inputURL: URL,
        format: DocumentFormat,
        dpi: CGFloat = 150,
        outputDirectory: URL? = nil,
        progressHandler: (@Sendable (Double) -> Void)? = nil
    ) throws -> [URL] {
        guard let doc = PDFDocument(url: inputURL) else {
            throw DocForgeError.invalidDocument("Could not read PDF at \(inputURL.lastPathComponent)")
        }

        let baseName = inputURL.deletingPathExtension().lastPathComponent
        let outDir: URL
        if let outputDirectory = outputDirectory {
            outDir = outputDirectory
        } else {
            outDir = try TemporaryFileManager.shared.createSessionDirectory()
        }
        var outputURLs: [URL] = []
        let pageCount = doc.pageCount

        for i in 0..<pageCount {
            guard let page = doc.page(at: i) else { continue }
            let mediaBox = page.bounds(for: .mediaBox)

            let scaleFactor = dpi / 72.0
            let pixelWidth = max(Int(mediaBox.width * scaleFactor), 1)
            let pixelHeight = max(Int(mediaBox.height * scaleFactor), 1)

            let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil,
                pixelsWide: pixelWidth,
                pixelsHigh: pixelHeight,
                bitsPerSample: 8,
                samplesPerPixel: 4,
                hasAlpha: format == .png,
                isPlanar: false,
                colorSpaceName: .deviceRGB,
                bytesPerRow: 0,
                bitsPerPixel: 0
            )

            guard let bitmapRep = rep else { continue }
            bitmapRep.size = mediaBox.size

            NSGraphicsContext.saveGraphicsState()
            let context = NSGraphicsContext(bitmapImageRep: bitmapRep)
            NSGraphicsContext.current = context

            // Fill white background for JPEG
            if format == .jpg || format == .jpeg {
                NSColor.white.setFill()
                CGRect(origin: .zero, size: mediaBox.size).fill()
            }

            page.draw(with: .mediaBox, to: context!.cgContext)
            NSGraphicsContext.restoreGraphicsState()

            let imageData: Data?
            let fileExt: String

            switch format {
            case .png:
                imageData = bitmapRep.representation(using: .png, properties: [:])
                fileExt = "png"
            case .jpg, .jpeg:
                imageData = bitmapRep.representation(using: .jpeg, properties: [.compressionFactor: 0.9])
                fileExt = "jpg"
            case .tiff:
                imageData = bitmapRep.representation(using: .tiff, properties: [:])
                fileExt = "tiff"
            default:
                imageData = bitmapRep.representation(using: .png, properties: [:])
                fileExt = "png"
            }

            guard let data = imageData else { continue }
            let fileName = "\(baseName)_page_\(String(format: "%03d", i + 1)).\(fileExt)"
            let fileURL = outDir.appendingPathComponent(fileName)
            try data.write(to: fileURL)
            outputURLs.append(fileURL)

            progressHandler?(Double(i + 1) / Double(pageCount))
        }

        return outputURLs
    }

    /// Extracts all text from a PDF document.
    public func extractText(from inputURL: URL) throws -> String {
        guard let doc = PDFDocument(url: inputURL) else {
            throw DocForgeError.invalidDocument("Could not read PDF at \(inputURL.lastPathComponent)")
        }

        var fullText = ""
        for i in 0..<doc.pageCount {
            if let page = doc.page(at: i), let pageString = page.string {
                fullText += "--- Page \(i + 1) ---\n\n"
                fullText += pageString.trimmingCharacters(in: .whitespacesAndNewlines)
                fullText += "\n\n"
            }
        }
        return fullText
    }

    /// Searches text inside a PDF and returns matching occurrences.
    public func search(query: String, in inputURL: URL) throws -> [PDFSearchResult] {
        guard let doc = PDFDocument(url: inputURL) else {
            throw DocForgeError.invalidDocument("Could not open PDF.")
        }

        let selections = doc.findString(query, withOptions: [.caseInsensitive])
        var results: [PDFSearchResult] = []

        for selection in selections {
            guard let page = selection.pages.first else { continue }
            let pageIndex = doc.index(for: page)
            let snippet = selection.string ?? query
            results.append(
                PDFSearchResult(
                    pageNumber: pageIndex + 1,
                    snippet: snippet,
                    bounds: selection.bounds(for: page)
                )
            )
        }

        return results
    }

    /// Reads and edits PDF metadata.
    public func updateMetadata(
        in inputURL: URL,
        options: PDFMetadataOptions,
        outputURL: URL
    ) throws {
        guard let doc = PDFDocument(url: inputURL) else {
            throw DocForgeError.invalidDocument("Could not open PDF.")
        }

        var attributes = doc.documentAttributes ?? [:]
        if let title = options.title { attributes[PDFDocumentAttribute.titleAttribute] = title }
        if let author = options.author { attributes[PDFDocumentAttribute.authorAttribute] = author }
        if let subject = options.subject { attributes[PDFDocumentAttribute.subjectAttribute] = subject }
        if let keywords = options.keywords { attributes[PDFDocumentAttribute.keywordsAttribute] = keywords }
        if let creator = options.creator { attributes[PDFDocumentAttribute.creatorAttribute] = creator }

        doc.documentAttributes = attributes

        guard doc.write(to: outputURL) else {
            throw DocForgeError.writeFailed(outputURL, underlying: "Failed to write PDF with updated metadata.")
        }
    }

    /// Adds a highlight annotation to a specific page rect.
    public func addHighlight(
        to document: PDFDocument,
        atPageIndex pageIndex: Int,
        bounds: CGRect,
        color: NSColor = NSColor.systemYellow
    ) {
        guard let page = document.page(at: pageIndex) else { return }
        let annotation = PDFAnnotation(
            bounds: bounds,
            forType: .highlight,
            withProperties: nil
        )
        annotation.color = color
        page.addAnnotation(annotation)
    }

    /// Adds a signature or stamp image onto a PDF page.
    public func addSignature(
        to document: PDFDocument,
        atPageIndex pageIndex: Int,
        signatureImage: NSImage,
        rect: CGRect
    ) {
        guard let page = document.page(at: pageIndex) else { return }
        let annotation = PDFAnnotation(
            bounds: rect,
            forType: .stamp,
            withProperties: nil
        )
        page.addAnnotation(annotation)
    }

    // MARK: - Range Parser Helper

    private func parsePageRanges(_ input: String, maxPage: Int) -> [[Int]] {
        var groups: [[Int]] = []
        let parts = input.components(separatedBy: ",")

        for part in parts {
            let trimmed = part.trimmingCharacters(in: .whitespaces)
            if trimmed.contains("-") {
                let rangeComponents = trimmed.components(separatedBy: "-")
                if rangeComponents.count == 2,
                   let start = Int(rangeComponents[0].trimmingCharacters(in: .whitespaces)),
                   let end = Int(rangeComponents[1].trimmingCharacters(in: .whitespaces)) {
                    let clampedStart = max(1, min(start, maxPage))
                    let clampedEnd = max(clampedStart, min(end, maxPage))
                    let pageList = Array(clampedStart...clampedEnd).map { $0 - 1 }
                    if !pageList.isEmpty { groups.append(pageList) }
                }
            } else if let singlePage = Int(trimmed) {
                if singlePage >= 1 && singlePage <= maxPage {
                    groups.append([singlePage - 1])
                }
            }
        }

        return groups.isEmpty ? [Array(0..<maxPage)] : groups
    }
}

public struct PDFSearchResult: Identifiable, Sendable {
    public let id = UUID()
    public let pageNumber: Int
    public let snippet: String
    public let bounds: CGRect
}
