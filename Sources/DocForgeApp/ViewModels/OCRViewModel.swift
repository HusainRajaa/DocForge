import SwiftUI
import AppKit
import PDFKit
import DocForgeKit

@MainActor
public final class OCRViewModel: ObservableObject {
    @Published public var loadedURL: URL?
    @Published public var previewImage: NSImage?
    @Published public var recognizedText: String = ""
    @Published public var recognizedLinesCount: Int = 0
    @Published public var averageConfidence: Float = 0.0
    @Published public var isCopied: Bool = false
    @Published public var status: ProcessingStatus = .idle
    @Published public var outputURL: URL?

    public init() {}

    public func loadFile(_ url: URL) {
        loadedURL = url
        outputURL = nil
        recognizedText = ""

        if url.pathExtension.lowercased() == "pdf" {
            if let doc = PDFKit.PDFDocument(url: url), let page = doc.page(at: 0) {
                previewImage = page.thumbnail(of: CGSize(width: 500, height: 700), for: .mediaBox)
            }
        } else {
            previewImage = NSImage(contentsOf: url)
        }

        executeOCR()
    }

    public func executeOCR() {
        guard let url = loadedURL else { return }
        status = .processing(progress: 0.2, message: "Extracting text with Vision AI...")

        Task {
            do {
                if url.pathExtension.lowercased() == "pdf" {
                    let text = try await OCREngine.shared.recognizePDFText(pdfURL: url) { prog in
                        Task { @MainActor in
                            self.status = .processing(progress: prog, message: "OCR on PDF (\(prog.formattedPercent))...")
                        }
                    }
                    recognizedText = text
                    recognizedLinesCount = text.components(separatedBy: .newlines).filter { !$0.isEmpty }.count
                    averageConfidence = 0.95
                } else {
                    let res = try await OCREngine.shared.recognizeImageText(imageURL: url)
                    recognizedText = res.fullText
                    recognizedLinesCount = res.lines.count
                    averageConfidence = res.averageConfidence
                }
                status = .idle
            } catch {
                status = .failed(error: error.localizedDescription)
            }
        }
    }

    public func copyToClipboard() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(recognizedText, forType: .string)
        isCopied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            self.isCopied = false
        }
    }

    public func exportAsText() {
        guard let url = loadedURL, !recognizedText.isEmpty else { return }
        let outDir = SettingsService.shared.defaultOutputDirectory
        let baseName = url.deletingPathExtension().lastPathComponent
        let targetURL = FileManagerService.shared.nonConflictingURL(for: "\(baseName)_ocr.txt", in: outDir)

        do {
            try recognizedText.write(to: targetURL, atomically: true, encoding: .utf8)
            HistoryService.shared.record(toolName: "OCR to TXT", inputURL: url, outputURL: targetURL)
            outputURL = targetURL
            status = .completed(outputURLs: [targetURL])
        } catch {
            status = .failed(error: error.localizedDescription)
        }
    }

    public func exportAsSearchablePDF() {
        guard let url = loadedURL else { return }
        status = .processing(progress: 0.2, message: "Generating searchable PDF...")

        let outDir = SettingsService.shared.defaultOutputDirectory
        let baseName = url.deletingPathExtension().lastPathComponent
        let targetURL = FileManagerService.shared.nonConflictingURL(for: "\(baseName)_searchable.pdf", in: outDir)

        Task {
            do {
                try await SearchablePDFBuilder.shared.createSearchablePDF(
                    inputURL: url,
                    outputURL: targetURL
                ) { prog in
                    Task { @MainActor in
                        self.status = .processing(progress: prog, message: "Building searchable PDF (\(prog.formattedPercent))...")
                    }
                }
                HistoryService.shared.record(toolName: "Searchable PDF", inputURL: url, outputURL: targetURL)
                outputURL = targetURL
                status = .completed(outputURLs: [targetURL])
            } catch {
                status = .failed(error: error.localizedDescription)
            }
        }
    }
}
