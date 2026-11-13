import Foundation
import PDFKit
import AppKit

public struct PDFComparisonResult: Sendable {
    public let documentAURL: URL
    public let documentBURL: URL
    public let pageCountA: Int
    public let pageCountB: Int
    public let arePageCountsEqual: Bool
    public let pageDiffs: [PageDiff]

    public struct PageDiff: Identifiable, Sendable {
        public let id: Int // Page index (1-based)
        public let textMatches: Bool
        public let textA: String
        public let textB: String
        public let diffSummary: String
    }
}

public final class PDFComparator: Sendable {
    public static let shared = PDFComparator()

    public init() {}

    public func compare(documentAURL: URL, documentBURL: URL) throws -> PDFComparisonResult {
        guard let docA = PDFDocument(url: documentAURL) else {
            throw DocForgeError.invalidDocument("Could not open first PDF at \(documentAURL.lastPathComponent)")
        }
        guard let docB = PDFDocument(url: documentBURL) else {
            throw DocForgeError.invalidDocument("Could not open second PDF at \(documentBURL.lastPathComponent)")
        }

        let countA = docA.pageCount
        let countB = docB.pageCount
        let maxPages = max(countA, countB)

        var diffs: [PDFComparisonResult.PageDiff] = []

        for i in 0..<maxPages {
            let pageNum = i + 1
            let pageA = i < countA ? docA.page(at: i) : nil
            let pageB = i < countB ? docB.page(at: i) : nil

            let textA = pageA?.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let textB = pageB?.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

            let isMatch = (textA == textB) && (pageA != nil) && (pageB != nil)
            let summary: String

            if pageA == nil {
                summary = "Page only present in second document."
            } else if pageB == nil {
                summary = "Page only present in first document."
            } else if isMatch {
                summary = "Content matches exactly."
            } else {
                let linesA = textA.components(separatedBy: .newlines).count
                let linesB = textB.components(separatedBy: .newlines).count
                summary = "Text differs (Doc A: \(linesA) lines, Doc B: \(linesB) lines)."
            }

            diffs.append(
                PDFComparisonResult.PageDiff(
                    id: pageNum,
                    textMatches: isMatch,
                    textA: textA,
                    textB: textB,
                    diffSummary: summary
                )
            )
        }

        return PDFComparisonResult(
            documentAURL: documentAURL,
            documentBURL: documentBURL,
            pageCountA: countA,
            pageCountB: countB,
            arePageCountsEqual: countA == countB,
            pageDiffs: diffs
        )
    }
}

