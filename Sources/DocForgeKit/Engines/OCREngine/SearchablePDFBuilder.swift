import Foundation
import CoreGraphics
import PDFKit
import AppKit

public final class SearchablePDFBuilder: Sendable {
    public static let shared = SearchablePDFBuilder()

    public init() {}

    /// Converts an image or scanned document into a searchable PDF with an invisible selectable text layer.
    public func createSearchablePDF(
        inputURL: URL,
        outputURL: URL,
        progressHandler: (@Sendable (Double) -> Void)? = nil
    ) async throws {
        let ext = inputURL.pathExtension.lowercased()

        if ext == "pdf" {
            try await processScannedPDF(inputURL: inputURL, outputURL: outputURL, progressHandler: progressHandler)
        } else {
            try await processImageFile(inputURL: inputURL, outputURL: outputURL)
            progressHandler?(1.0)
        }
    }

    private func processImageFile(inputURL: URL, outputURL: URL) async throws {
        guard let nsImage = NSImage(contentsOf: inputURL),
              let cgImage = nsImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw DocForgeError.invalidDocument("Could not load image at \(inputURL.lastPathComponent)")
        }

        let ocrResult = try await OCREngine.shared.recognizeCGImage(cgImage: cgImage)

        let imageSize = CGSize(width: cgImage.width, height: cgImage.height)
        var mediaBox = CGRect(origin: .zero, size: imageSize)

        guard let consumer = CGDataConsumer(url: outputURL as CFURL),
              let context = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else {
            throw DocForgeError.writeFailed(outputURL, underlying: "Failed to initialize PDF context.")
        }

        context.beginPage(mediaBox: &mediaBox)

        // 1. Draw original scanned image
        context.draw(cgImage, in: mediaBox)

        // 2. Draw invisible text layer
        drawInvisibleText(lines: ocrResult.lines, pageSize: imageSize, in: context)

        context.endPage()
        context.closePDF()
    }

    private func processScannedPDF(
        inputURL: URL,
        outputURL: URL,
        progressHandler: (@Sendable (Double) -> Void)?
    ) async throws {
        guard let sourceDoc = PDFDocument(url: inputURL) else {
            throw DocForgeError.invalidDocument("Could not open PDF.")
        }

        let totalPages = sourceDoc.pageCount
        guard totalPages > 0 else { throw DocForgeError.emptyDocument }

        // Create temporary PDF with pages
        guard let consumer = CGDataConsumer(url: outputURL as CFURL) else {
            throw DocForgeError.writeFailed(outputURL, underlying: "Unable to create PDF consumer.")
        }

        var firstBox = sourceDoc.page(at: 0)?.bounds(for: .mediaBox) ?? CGRect(x: 0, y: 0, width: 612, height: 792)
        guard let pdfContext = CGContext(consumer: consumer, mediaBox: &firstBox, nil) else {
            throw DocForgeError.writeFailed(outputURL, underlying: "Unable to create PDF context.")
        }

        for i in 0..<totalPages {
            guard let page = sourceDoc.page(at: i) else { continue }
            var pageMediaBox = page.bounds(for: .mediaBox)

            // Render page image
            let scale: CGFloat = 150.0 / 72.0
            let pixelW = max(Int(pageMediaBox.width * scale), 1)
            let pixelH = max(Int(pageMediaBox.height * scale), 1)

            let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil,
                pixelsWide: pixelW,
                pixelsHigh: pixelH,
                bitsPerSample: 8,
                samplesPerPixel: 4,
                hasAlpha: false,
                isPlanar: false,
                colorSpaceName: .deviceRGB,
                bytesPerRow: 0,
                bitsPerPixel: 0
            )

            if let rep = rep {
                rep.size = pageMediaBox.size
                NSGraphicsContext.saveGraphicsState()
                let ctx = NSGraphicsContext(bitmapImageRep: rep)
                NSGraphicsContext.current = ctx
                NSColor.white.setFill()
                pageMediaBox.fill()
                page.draw(with: .mediaBox, to: ctx!.cgContext)
                NSGraphicsContext.restoreGraphicsState()

                if let cgImage = rep.cgImage {
                    let ocrResult = try await OCREngine.shared.recognizeCGImage(cgImage: cgImage)

                    pdfContext.beginPage(mediaBox: &pageMediaBox)
                    pdfContext.draw(cgImage, in: pageMediaBox)
                    drawInvisibleText(lines: ocrResult.lines, pageSize: pageMediaBox.size, in: pdfContext)
                    pdfContext.endPage()
                }
            }

            progressHandler?(Double(i + 1) / Double(totalPages))
        }

        pdfContext.closePDF()
    }

    private func drawInvisibleText(lines: [OCRLine], pageSize: CGSize, in context: CGContext) {
        context.saveGState()

        // Set invisible text drawing mode so text is selectable/searchable without showing double letters
        context.setTextDrawingMode(.invisible)

        for line in lines {
            // Vision coordinates: x from 0..1 (left to right), y from 0..1 (bottom to top)
            let normBox = line.boundingBox
            let x = normBox.origin.x * pageSize.width
            let y = normBox.origin.y * pageSize.height
            let height = normBox.size.height * pageSize.height

            let fontSize = max(height * 0.85, 6.0)
            let font = NSFont.systemFont(ofSize: fontSize)

            let attributes: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: NSColor.clear
            ]

            let attributedString = NSAttributedString(string: line.text, attributes: attributes)
            let lineRef = CTLineCreateWithAttributedString(attributedString)

            context.textPosition = CGPoint(x: x, y: y)
            CTLineDraw(lineRef, context)
        }

        context.restoreGState()
    }
}

