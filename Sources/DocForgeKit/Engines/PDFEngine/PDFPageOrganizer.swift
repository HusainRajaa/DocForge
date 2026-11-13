import Foundation
import PDFKit
import AppKit

public struct PDFPageItem: Identifiable, Sendable {
    public let id: UUID
    public var originalIndex: Int
    public var rotation: Int // 0, 90, 180, 270
    public var isSelected: Bool

    public init(id: UUID = UUID(), originalIndex: Int, rotation: Int = 0, isSelected: Bool = false) {
        self.id = id
        self.originalIndex = originalIndex
        self.rotation = rotation
        self.isSelected = isSelected
    }
}

public final class PDFPageOrganizer: Sendable {
    public static let shared = PDFPageOrganizer()

    public init() {}

    /// Renders a thumbnail NSImage for a specific page of a PDF document.
    public func renderThumbnail(for page: PDFPage, targetSize: CGSize = CGSize(width: 200, height: 260)) -> NSImage {
        return page.thumbnail(of: targetSize, for: .mediaBox)
    }

    /// Rotates a single page by 90 degrees clockwise or counter-clockwise.
    public func rotatePage(in document: PDFDocument, at index: Int, clockwise: Bool = true) {
        guard let page = document.page(at: index) else { return }
        let currentRotation = page.rotation
        let delta = clockwise ? 90 : -90
        var newRotation = (currentRotation + delta) % 360
        if newRotation < 0 { newRotation += 360 }
        page.rotation = newRotation
    }

    /// Rotates all pages in the document.
    public func rotateAllPages(in document: PDFDocument, degrees: Int) {
        for i in 0..<document.pageCount {
            guard let page = document.page(at: i) else { continue }
            let newRotation = (page.rotation + degrees) % 360
            page.rotation = newRotation < 0 ? (newRotation + 360) : newRotation
        }
    }

    /// Deletes pages at the specified indices.
    public func deletePages(in document: PDFDocument, at indices: Set<Int>) {
        let sorted = indices.sorted(by: >)
        for index in sorted {
            if index >= 0 && index < document.pageCount {
                document.removePage(at: index)
            }
        }
    }

    /// Duplicates a page at a specific index.
    public func duplicatePage(in document: PDFDocument, at index: Int) {
        guard let page = document.page(at: index),
              let copiedPage = page.copy() as? PDFPage else { return }
        document.insert(copiedPage, at: index + 1)
    }

    /// Moves a page from one index to another.
    public func movePage(in document: PDFDocument, from sourceIndex: Int, to destinationIndex: Int) {
        guard sourceIndex >= 0 && sourceIndex < document.pageCount,
              destinationIndex >= 0 && destinationIndex <= document.pageCount,
              sourceIndex != destinationIndex,
              let page = document.page(at: sourceIndex) else { return }

        document.removePage(at: sourceIndex)
        let targetIndex = destinationIndex > sourceIndex ? destinationIndex - 1 : destinationIndex
        document.insert(page, at: min(targetIndex, document.pageCount))
    }

    /// Inserts a blank page at the given index.
    public func insertBlankPage(in document: PDFDocument, at index: Int, size: CGSize = CGSize(width: 595.28, height: 841.89)) {
        let image = NSImage(size: size, flipped: false) { rect in
            NSColor.white.setFill()
            rect.fill()
            return true
        }
        if let page = PDFPage(image: image) {
            document.insert(page, at: min(index, document.pageCount))
        }
    }

    /// Removes blank pages from document.
    public func removeBlankPages(in document: PDFDocument) -> Int {
        var removedCount = 0
        var i = document.pageCount - 1
        while i >= 0 {
            if let page = document.page(at: i) {
                let text = (page.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                if text.isEmpty {
                    // Check if image is blank/solid
                    let thumb = page.thumbnail(of: CGSize(width: 64, height: 64), for: .mediaBox)
                    if isImageEffectivelyBlank(thumb) {
                        document.removePage(at: i)
                        removedCount += 1
                    }
                }
            }
            i -= 1
        }
        return removedCount
    }

    private func isImageEffectivelyBlank(_ image: NSImage) -> Bool {
        guard let tiffData = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiffData) else { return false }

        let width = rep.pixelsWide
        let height = rep.pixelsHigh
        guard width > 0 && height > 0 else { return true }

        var nonWhitePixels = 0
        let threshold: CGFloat = 0.98

        for y in stride(from: 0, to: height, by: 4) {
            for x in stride(from: 0, to: width, by: 4) {
                if let color = rep.colorAt(x: x, y: y) {
                    if color.redComponent < threshold || color.greenComponent < threshold || color.blueComponent < threshold {
                        nonWhitePixels += 1
                        if nonWhitePixels > 5 {
                            return false
                        }
                    }
                }
            }
        }
        return true
    }
}
