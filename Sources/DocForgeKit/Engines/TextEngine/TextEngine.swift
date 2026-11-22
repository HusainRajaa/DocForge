import Foundation
import AppKit
import PDFKit

public final class TextEngine: DocumentConverter, Sendable {
    public static let shared = TextEngine()

    public let engineName = "TextEngine"

    public let supportedInputFormats: [DocumentFormat] = [
        .txt, .rtf, .html, .md
    ]

    public let supportedOutputFormats: [DocumentFormat] = [
        .pdf, .txt, .html, .rtf
    ]

    public init() {}

    public func convert(
        input: URL,
        output: URL,
        progressHandler: (@Sendable (Double) -> Void)? = nil
    ) async throws -> URL {
        guard let inputFormat = DocumentFormat.from(url: input),
              let outputFormat = DocumentFormat.from(url: output) else {
            throw DocForgeError.unsupportedConversion(from: .txt, to: .pdf)
        }

        progressHandler?(0.2)

        switch (inputFormat, outputFormat) {
        case (.html, .pdf):
            try await WebKitPDFRenderer.shared.renderHTMLToPDF(htmlURL: input, outputURL: output)

        case (.md, .pdf):
            let mdContent = try String(contentsOf: input, encoding: .utf8)
            let htmlString = markdownToHTML(mdContent)
            let tempHTML = TemporaryFileManager.shared.temporaryFileURL(prefix: "md_convert", extension: "html")
            try htmlString.write(to: tempHTML, atomically: true, encoding: .utf8)
            defer { TemporaryFileManager.shared.cleanup(url: tempHTML) }
            try await WebKitPDFRenderer.shared.renderHTMLToPDF(htmlURL: tempHTML, outputURL: output)

        case (.txt, .pdf):
            let text = try String(contentsOf: input, encoding: .utf8)
            try renderTextToPDF(text: text, outputURL: output)

        case (.rtf, .pdf):
            let attributed = try NSAttributedString(url: input, options: [.documentType: NSAttributedString.DocumentType.rtf], documentAttributes: nil)
            try renderAttributedStringToPDF(attrStr: attributed, outputURL: output)

        case (.md, .html):
            let mdContent = try String(contentsOf: input, encoding: .utf8)
            let html = markdownToHTML(mdContent)
            try html.write(to: output, atomically: true, encoding: .utf8)

        case (.rtf, .txt):
            let attributed = try NSAttributedString(url: input, options: [.documentType: NSAttributedString.DocumentType.rtf], documentAttributes: nil)
            try attributed.string.write(to: output, atomically: true, encoding: .utf8)

        case (.txt, .html):
            let text = try String(contentsOf: input, encoding: .utf8)
            let html = "<!DOCTYPE html><html><head><meta charset='utf-8'></head><body style='font-family: system-ui; white-space: pre-wrap;'>\(escapeHTML(text))</body></html>"
            try html.write(to: output, atomically: true, encoding: .utf8)

        default:
            throw DocForgeError.unsupportedConversion(from: inputFormat, to: outputFormat)
        }

        progressHandler?(1.0)
        return output
    }

    // MARK: - Private Render Helpers

    private func renderTextToPDF(text: String, outputURL: URL) throws {
        let font = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 4

        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.textColor,
            .paragraphStyle: paragraph
        ]

        let attrStr = NSAttributedString(string: text, attributes: attrs)
        try renderAttributedStringToPDF(attrStr: attrStr, outputURL: outputURL)
    }

    private func renderAttributedStringToPDF(attrStr: NSAttributedString, outputURL: URL) throws {
        let pageSize = CGSize(width: 612, height: 792) // Letter
        let margin: CGFloat = 54
        let printableRect = CGRect(x: margin, y: margin, width: pageSize.width - (margin * 2), height: pageSize.height - (margin * 2))

        var mediaBox = CGRect(origin: .zero, size: pageSize)
        guard let consumer = CGDataConsumer(url: outputURL as CFURL),
              let context = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else {
            throw DocForgeError.writeFailed(outputURL, underlying: "Could not create PDF context.")
        }

        let framesetter = CTFramesetterCreateWithAttributedString(attrStr as CFAttributedString)
        var textRange = CFRange(location: 0, length: 0)
        var pageIndex = 0

        while textRange.location < attrStr.length {
            pageIndex += 1
            context.beginPage(mediaBox: &mediaBox)

            // Draw text
            context.saveGState()
            // Flip coordinates for text drawing
            context.textMatrix = .identity
            context.translateBy(x: 0, y: pageSize.height)
            context.scaleBy(x: 1.0, y: -1.0)

            let flippedRect = CGRect(x: margin, y: margin, width: printableRect.width, height: printableRect.height)
            let flippedPath = CGPath(rect: flippedRect, transform: nil)
            let flippedFrame = CTFramesetterCreateFrame(framesetter, textRange, flippedPath, nil)
            CTFrameDraw(flippedFrame, context)
            context.restoreGState()

            let frameRange = CTFrameGetVisibleStringRange(flippedFrame)
            if frameRange.length == 0 {
                // Safeguard against infinite loop if text doesn't fit
                context.endPage()
                break
            }
            textRange.location += frameRange.length

            context.endPage()
        }

        context.closePDF()
    }

    private func markdownToHTML(_ markdown: String) -> String {
        var htmlBody = ""
        let lines = markdown.components(separatedBy: .newlines)

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("### ") {
                let text = String(trimmed.dropFirst(4))
                htmlBody += "<h3>\(escapeHTML(text))</h3>\n"
            } else if trimmed.hasPrefix("## ") {
                let text = String(trimmed.dropFirst(3))
                htmlBody += "<h2>\(escapeHTML(text))</h2>\n"
            } else if trimmed.hasPrefix("# ") {
                let text = String(trimmed.dropFirst(2))
                htmlBody += "<h1>\(escapeHTML(text))</h1>\n"
            } else if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") {
                let text = String(trimmed.dropFirst(2))
                htmlBody += "<li>\(escapeHTML(text))</li>\n"
            } else if trimmed.isEmpty {
                htmlBody += "<br/>\n"
            } else {
                htmlBody += "<p>\(escapeHTML(line))</p>\n"
            }
        }

        return """
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="utf-8">
            <style>
                body {
                    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
                    padding: 40px;
                    line-height: 1.6;
                    color: #222;
                }
                h1 { border-bottom: 2px solid #eaecef; padding-bottom: 8px; }
                h2 { border-bottom: 1px solid #eaecef; padding-bottom: 6px; }
                code { background: #f6f8fa; padding: 2px 5px; border-radius: 4px; font-family: monospace; }
            </style>
        </head>
        <body>
            \(htmlBody)
        </body>
        </html>
        """
    }

    private func escapeHTML(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }
}
