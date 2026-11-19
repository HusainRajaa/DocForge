import Foundation
import PDFKit
import AppKit

public final class ImageToPDFBuilder: Sendable {
    public static let shared = ImageToPDFBuilder()

    public init() {}

    /// Builds a single PDF containing one or more images laid out according to the options.
    public func buildPDF(
        imageURLs: [URL],
        options: ImageToPDFOptions = ImageToPDFOptions(),
        outputURL: URL,
        progressHandler: (@Sendable (Double) -> Void)? = nil
    ) throws {
        guard !imageURLs.isEmpty else {
            throw DocForgeError.invalidDocument("No images provided for PDF conversion.")
        }

        let pdfDocument = PDFDocument()
        let count = imageURLs.count

        for (index, url) in imageURLs.enumerated() {
            guard let image = NSImage(contentsOf: url),
                  let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
                continue
            }

            let imageSize = CGSize(width: cgImage.width, height: cgImage.height)

            // Determine Page Dimensions
            var pageSize: CGSize
            if options.pageSize == .fitToImage {
                pageSize = imageSize
            } else {
                let baseDimensions = options.pageSize.dimensions
                let isImageLandscape = imageSize.width > imageSize.height

                switch options.orientation {
                case .auto:
                    if isImageLandscape {
                        pageSize = CGSize(width: max(baseDimensions.width, baseDimensions.height),
                                          height: min(baseDimensions.width, baseDimensions.height))
                    } else {
                        pageSize = CGSize(width: min(baseDimensions.width, baseDimensions.height),
                                          height: max(baseDimensions.width, baseDimensions.height))
                    }
                case .portrait:
                    pageSize = CGSize(width: min(baseDimensions.width, baseDimensions.height),
                                      height: max(baseDimensions.width, baseDimensions.height))
                case .landscape:
                    pageSize = CGSize(width: max(baseDimensions.width, baseDimensions.height),
                                      height: min(baseDimensions.width, baseDimensions.height))
                }
            }

            let margin = options.margin.points
            let contentRect = CGRect(
                x: margin,
                y: margin,
                width: max(pageSize.width - (margin * 2), 1),
                height: max(pageSize.height - (margin * 2), 1)
            )

            // Calculate Draw Rect based on Fit Mode
            let drawRect: CGRect
            switch options.fitMode {
            case .stretch:
                drawRect = contentRect

            case .fit:
                let scaleW = contentRect.width / imageSize.width
                let scaleH = contentRect.height / imageSize.height
                let scale = min(scaleW, scaleH)
                let drawnW = imageSize.width * scale
                let drawnH = imageSize.height * scale
                drawRect = CGRect(
                    x: contentRect.midX - (drawnW / 2.0),
                    y: contentRect.midY - (drawnH / 2.0),
                    width: drawnW,
                    height: drawnH
                )

            case .fill:
                let scaleW = contentRect.width / imageSize.width
                let scaleH = contentRect.height / imageSize.height
                let scale = max(scaleW, scaleH)
                let drawnW = imageSize.width * scale
                let drawnH = imageSize.height * scale
                drawRect = CGRect(
                    x: contentRect.midX - (drawnW / 2.0),
                    y: contentRect.midY - (drawnH / 2.0),
                    width: drawnW,
                    height: drawnH
                )
            }

            let renderedImage = NSImage(size: pageSize, flipped: false) { rect in
                guard let context = NSGraphicsContext.current?.cgContext else { return false }

                // Fill white background
                NSColor.white.setFill()
                rect.fill()

                context.saveGState()
                if options.fitMode == .fill {
                    context.clip(to: contentRect)
                }

                context.interpolationQuality = .high
                context.draw(cgImage, in: drawRect)
                context.restoreGState()

                return true
            }

            if let page = PDFPage(image: renderedImage) {
                pdfDocument.insert(page, at: pdfDocument.pageCount)
            }

            progressHandler?(Double(index + 1) / Double(count))
        }

        guard pdfDocument.pageCount > 0 else {
            throw DocForgeError.invalidDocument("Failed to render pages from images.")
        }

        guard pdfDocument.write(to: outputURL) else {
            throw DocForgeError.writeFailed(outputURL, underlying: "Failed to save generated PDF.")
        }
    }
}

