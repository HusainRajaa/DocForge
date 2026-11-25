import SwiftUI
import PDFKit
import AppKit
import DocForgeKit

public struct PageCardModel: Identifiable {
    public let id = UUID()
    public var pageIndex: Int // current 0-based index
    public var originalPageNumber: Int // original 1-based index
    public var thumbnail: NSImage?
    public var isSelected: Bool = false
    public var rotation: Int = 0
}

@MainActor
public final class PageOrganizerViewModel: ObservableObject {
    @Published public var loadedPDFURL: URL?
    @Published public var pdfDocument: PDFDocument?
    @Published public var pages: [PageCardModel] = []
    @Published public var status: ProcessingStatus = .idle
    @Published public var previewPageIndex: Int?
    @Published public var previewImage: NSImage?
    @Published public var outputURL: URL?

    public init() {}

    public func loadDocument(url: URL) {
        loadedPDFURL = url
        outputURL = nil
        guard let doc = PDFDocument(url: url) else {
            status = .failed(error: "Could not open PDF file.")
            return
        }

        pdfDocument = doc
        generatePageCards(for: doc)
    }

    private func generatePageCards(for doc: PDFDocument) {
        var cardList: [PageCardModel] = []
        for i in 0..<doc.pageCount {
            cardList.append(PageCardModel(
                pageIndex: i,
                originalPageNumber: i + 1,
                thumbnail: nil,
                isSelected: false,
                rotation: doc.page(at: i)?.rotation ?? 0
            ))
        }
        pages = cardList

        // Render thumbnails asynchronously
        Task {
            for (idx, _) in cardList.enumerated() {
                if let page = doc.page(at: idx) {
                    let thumb = PDFPageOrganizer.shared.renderThumbnail(for: page)
                    if idx < pages.count {
                        pages[idx].thumbnail = thumb
                    }
                }
            }
        }
    }

    public func selectAll() {
        for i in 0..<pages.count {
            pages[i].isSelected = true
        }
    }

    public func deselectAll() {
        for i in 0..<pages.count {
            pages[i].isSelected = false
        }
    }

    public func rotatePage(at index: Int, clockwise: Bool = true) {
        guard let doc = pdfDocument, index >= 0 && index < doc.pageCount else { return }
        PDFPageOrganizer.shared.rotatePage(in: doc, at: index, clockwise: clockwise)
        if let page = doc.page(at: index) {
            pages[index].rotation = page.rotation
            pages[index].thumbnail = PDFPageOrganizer.shared.renderThumbnail(for: page)
        }
    }

    public func rotateSelected(clockwise: Bool = true) {
        for i in 0..<pages.count where pages[i].isSelected {
            rotatePage(at: i, clockwise: clockwise)
        }
    }

    public func deletePage(at index: Int) {
        guard let doc = pdfDocument, index >= 0 && index < doc.pageCount else { return }
        PDFPageOrganizer.shared.deletePages(in: doc, at: [index])
        reloadCurrentDoc()
    }

    public func deleteSelected() {
        guard let doc = pdfDocument else { return }
        let selectedIndices = Set(pages.enumerated().filter { $0.element.isSelected }.map { $0.offset })
        PDFPageOrganizer.shared.deletePages(in: doc, at: selectedIndices)
        reloadCurrentDoc()
    }

    public func duplicatePage(at index: Int) {
        guard let doc = pdfDocument, index >= 0 && index < doc.pageCount else { return }
        PDFPageOrganizer.shared.duplicatePage(in: doc, at: index)
        reloadCurrentDoc()
    }

    public func duplicateSelected() {
        guard let doc = pdfDocument else { return }
        let selected = pages.enumerated().filter { $0.element.isSelected }.map { $0.offset }
        for idx in selected.reversed() {
            PDFPageOrganizer.shared.duplicatePage(in: doc, at: idx)
        }
        reloadCurrentDoc()
    }

    public func insertBlankPage(at index: Int) {
        guard let doc = pdfDocument else { return }
        PDFPageOrganizer.shared.insertBlankPage(in: doc, at: index)
        reloadCurrentDoc()
    }

    public func removeBlankPages() {
        guard let doc = pdfDocument else { return }
        _ = PDFPageOrganizer.shared.removeBlankPages(in: doc)
        reloadCurrentDoc()
    }

    public func movePage(from sourceIndex: Int, to destinationIndex: Int) {
        guard let doc = pdfDocument else { return }
        PDFPageOrganizer.shared.movePage(in: doc, from: sourceIndex, to: destinationIndex)
        reloadCurrentDoc()
    }

    public func showPreview(for index: Int) {
        guard let doc = pdfDocument, let page = doc.page(at: index) else { return }
        previewPageIndex = index + 1
        previewImage = page.thumbnail(of: CGSize(width: 800, height: 1100), for: .mediaBox)
    }

    public func extractSelected(outputDirectory: URL? = nil) {
        guard pdfDocument != nil, let loadedURL = loadedPDFURL else { return }
        let selectedIndices = IndexSet(pages.enumerated().filter { $0.element.isSelected }.map { $0.offset })
        guard !selectedIndices.isEmpty else {
            status = .failed(error: "No pages selected for extraction.")
            return
        }

        let outDir = outputDirectory ?? SettingsService.shared.defaultOutputDirectory
        let baseName = loadedURL.deletingPathExtension().lastPathComponent
        let targetURL = FileManagerService.shared.nonConflictingURL(for: "\(baseName)_extracted.pdf", in: outDir)

        do {
            try PDFEngine.shared.extractPages(from: loadedURL, pageIndices: selectedIndices, outputURL: targetURL)
            HistoryService.shared.record(toolName: "Extracted Pages", inputURL: loadedURL, outputURL: targetURL)
            outputURL = targetURL
            status = .completed(outputURLs: [targetURL])
        } catch {
            status = .failed(error: error.localizedDescription)
        }
    }

    public func exportDocument(outputDirectory: URL? = nil) {
        guard let doc = pdfDocument, let loadedURL = loadedPDFURL else { return }
        let outDir = outputDirectory ?? SettingsService.shared.defaultOutputDirectory
        let baseName = loadedURL.deletingPathExtension().lastPathComponent
        let targetURL = FileManagerService.shared.nonConflictingURL(for: "\(baseName)_organized.pdf", in: outDir)

        if doc.write(to: targetURL) {
            HistoryService.shared.record(toolName: "Organized PDF", inputURL: loadedURL, outputURL: targetURL)
            outputURL = targetURL
            status = .completed(outputURLs: [targetURL])
        } else {
            status = .failed(error: "Failed to write modified PDF to disk.")
        }
    }

    private func reloadCurrentDoc() {
        guard let doc = pdfDocument else { return }
        generatePageCards(for: doc)
    }
}
