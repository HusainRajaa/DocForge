import Foundation
import PDFKit
import AppKit

public final class PDFWatermarker: Sendable {
    public static let shared = PDFWatermarker()

    public init() {}

    /// Applies a text watermark to all pages of the document.
    public func applyTextWatermark(
        to document: PDFDocument,
        text: String,
        fontSize: CGFloat = 48,
        opacity: CGFloat = 0.25,
        rotationDegrees: CGFloat = 45,
        color: NSColor = NSColor.gray
    ) -> PDFDocument {
        let totalPages = document.pageCount
        guard totalPages > 0 else { return document }

        let newDoc = PDFDocument()

        for i in 0..<totalPages {
            guard let page = document.page(at: i) else { continue }
            let bounds = page.bounds(for: .mediaBox)

            let image = NSImage(size: bounds.size, flipped: false) { rect in
                guard let context = NSGraphicsContext.current?.cgContext else { return false }

                // Draw existing page content
                page.draw(with: .mediaBox, to: context)

                // Overlay watermark
                context.saveGState()
                context.setAlpha(opacity)

                let font = NSFont.boldSystemFont(ofSize: fontSize)
                let attributes: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .foregroundColor: color
                ]

                let attributedText = NSAttributedString(string: text, attributes: attributes)
                let textSize = attributedText.size()

                // Rotate around center
                context.translateBy(x: rect.midX, y: rect.midY)
                context.rotate(by: rotationDegrees * .pi / 180.0)

                let drawRect = CGRect(
                    x: -textSize.width / 2.0,
                    y: -textSize.height / 2.0,
                    width: textSize.width,
                    height: textSize.height
                )
                attributedText.draw(in: drawRect)

                context.restoreGState()
                return true
            }

            if let newPage = PDFPage(image: image) {
                newDoc.insert(newPage, at: newDoc.pageCount)
            }
        }

        return newDoc
    }

    /// Applies an image watermark (such as a logo or stamp) to all pages.
    public func applyImageWatermark(
        to document: PDFDocument,
        imageURL: URL,
        opacity: CGFloat = 0.3,
        scale: CGFloat = 0.4
    ) throws -> PDFDocument {
        guard let watermarkImage = NSImage(contentsOf: imageURL) else {
            throw DocForgeError.invalidDocument("Could not load watermark image.")
        }

        let totalPages = document.pageCount
        guard totalPages > 0 else { return document }

        let newDoc = PDFDocument()

        for i in 0..<totalPages {
            guard let page = document.page(at: i) else { continue }
            let bounds = page.bounds(for: .mediaBox)

            let composite = NSImage(size: bounds.size, flipped: false) { rect in
                guard let context = NSGraphicsContext.current?.cgContext else { return false }

                // Draw page
                page.draw(with: .mediaBox, to: context)

                // Draw watermark image in center
                context.saveGState()
                context.setAlpha(opacity)

                let targetWidth = rect.width * scale
                let aspectRatio = watermarkImage.size.height / max(watermarkImage.size.width, 1)
                let targetHeight = targetWidth * aspectRatio

                let targetRect = CGRect(
                    x: rect.midX - targetWidth / 2.0,
                    y: rect.midY - targetHeight / 2.0,
                    width: targetWidth,
                    height: targetHeight
                )

                if let cgImage = watermarkImage.cgImage(forProposedRect: nil, context: nil, hints: nil) {
                    context.draw(cgImage, in: targetRect)
                }

                context.restoreGState()
                return true
            }

            if let newPage = PDFPage(image: composite) {
                newDoc.insert(newPage, at: newDoc.pageCount)
            }
        }

        return newDoc
    }

    /// Adds page numbering (e.g., "Page 1 of 5") to all pages.
    public func applyPageNumbers(
        to document: PDFDocument,
        options: PDFPageNumberOptions
    ) -> PDFDocument {
        let totalPages = document.pageCount
        guard totalPages > 0 else { return document }

        let newDoc = PDFDocument()

        for i in 0..<totalPages {
            guard let page = document.page(at: i) else { continue }
            let bounds = page.bounds(for: .mediaBox)
            let pageNum = options.startPage + i

            let image = NSImage(size: bounds.size, flipped: false) { rect in
                guard let context = NSGraphicsContext.current?.cgContext else { return false }

                page.draw(with: .mediaBox, to: context)

                let text = options.formatString
                    .replacingOccurrences(of: "{n}", with: "\(pageNum)")
                    .replacingOccurrences(of: "{total}", with: "\(totalPages)")

                let font = NSFont.systemFont(ofSize: options.fontSize)
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .foregroundColor: NSColor.secondaryLabelColor
                ]
                let attrStr = NSAttributedString(string: text, attributes: attrs)
                let strSize = attrStr.size()

                var drawPoint: CGPoint
                let margin: CGFloat = 24.0

                switch options.position {
                case .bottomCenter:
                    drawPoint = CGPoint(x: rect.midX - strSize.width / 2, y: margin)
                case .bottomRight:
                    drawPoint = CGPoint(x: rect.maxX - strSize.width - margin, y: margin)
                case .topCenter:
                    drawPoint = CGPoint(x: rect.midX - strSize.width / 2, y: rect.maxY - margin - strSize.height)
                case .topRight:
                    drawPoint = CGPoint(x: rect.maxX - strSize.width - margin, y: rect.maxY - margin - strSize.height)
                }

                attrStr.draw(at: drawPoint)
                return true
            }

            if let newPage = PDFPage(image: image) {
                newDoc.insert(newPage, at: newDoc.pageCount)
            }
        }

        return newDoc
    }

    /// Adds headers and footers to all pages.
    public func applyHeaderFooter(
        to document: PDFDocument,
        options: PDFHeaderFooterOptions
    ) -> PDFDocument {
        let totalPages = document.pageCount
        guard totalPages > 0 else { return document }

        let newDoc = PDFDocument()

        for i in 0..<totalPages {
            guard let page = document.page(at: i) else { continue }
            let bounds = page.bounds(for: .mediaBox)

            let composite = NSImage(size: bounds.size, flipped: false) { rect in
                guard let context = NSGraphicsContext.current?.cgContext else { return false }

                page.draw(with: .mediaBox, to: context)

                let font = NSFont.systemFont(ofSize: options.fontSize)
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .foregroundColor: NSColor.secondaryLabelColor
                ]

                let margin: CGFloat = 24.0

                // Header Left
                if !options.headerLeft.isEmpty {
                    let str = NSAttributedString(string: options.headerLeft, attributes: attrs)
                    str.draw(at: CGPoint(x: margin, y: rect.maxY - margin - str.size().height))
                }

                // Header Right
                if !options.headerRight.isEmpty {
                    let str = NSAttributedString(string: options.headerRight, attributes: attrs)
                    str.draw(at: CGPoint(x: rect.maxX - margin - str.size().width, y: rect.maxY - margin - str.size().height))
                }

                // Footer Left
                if !options.footerLeft.isEmpty {
                    let str = NSAttributedString(string: options.footerLeft, attributes: attrs)
                    str.draw(at: CGPoint(x: margin, y: margin))
                }

                // Footer Right
                if !options.footerRight.isEmpty {
                    let str = NSAttributedString(string: options.footerRight, attributes: attrs)
                    str.draw(at: CGPoint(x: rect.maxX - margin - str.size().width, y: margin))
                }

                return true
            }

            if let newPage = PDFPage(image: composite) {
                newDoc.insert(newPage, at: newDoc.pageCount)
            }
        }

        return newDoc
    }
}

