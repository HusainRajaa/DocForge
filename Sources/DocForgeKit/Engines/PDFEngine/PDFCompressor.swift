import Foundation
import PDFKit
import AppKit

public final class PDFCompressor: Sendable {
    public static let shared = PDFCompressor()

    public init() {}

    /// Compresses a PDF document according to the chosen compression level.
    public func compress(
        document: PDFDocument,
        level: PDFCompressionLevel = .medium,
        progressHandler: (@Sendable (Double) -> Void)? = nil
    ) throws -> PDFDocument {
        let pageCount = document.pageCount
        guard pageCount > 0 else { throw DocForgeError.emptyDocument }

        let compressedDoc = PDFDocument()
        let dpi = level.maxResolutionDPI
        let quality = level.imageQuality

        for i in 0..<pageCount {
            guard let page = document.page(at: i) else { continue }
            let mediaBox = page.bounds(for: .mediaBox)

            // Calculate pixel dimensions for the target DPI (standard PDF point is 1/72 inch)
            let scaleFactor = dpi / 72.0
            let pixelWidth = max(Int(mediaBox.width * scaleFactor), 1)
            let pixelHeight = max(Int(mediaBox.height * scaleFactor), 1)

            let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil,
                pixelsWide: pixelWidth,
                pixelsHigh: pixelHeight,
                bitsPerSample: 8,
                samplesPerPixel: 4,
                hasAlpha: true,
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

            // Draw PDF page into bitmap
            page.draw(with: .mediaBox, to: context!.cgContext)
            NSGraphicsContext.restoreGraphicsState()

            // Re-compress as JPEG
            let compressionProps: [NSBitmapImageRep.PropertyKey: Any] = [
                .compressionFactor: quality
            ]

            guard let jpegData = bitmapRep.representation(using: .jpeg, properties: compressionProps),
                  let compressedImage = NSImage(data: jpegData),
                  let newPage = PDFPage(image: compressedImage) else {
                continue
            }

            compressedDoc.insert(newPage, at: compressedDoc.pageCount)
            progressHandler?(Double(i + 1) / Double(pageCount))
        }

        return compressedDoc
    }
}

