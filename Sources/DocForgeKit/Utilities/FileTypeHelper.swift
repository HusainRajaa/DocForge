import Foundation
import UniformTypeIdentifiers

public enum FileTypeHelper {
    /// Detects format from URL path extension and header magic bytes.
    public static func detectFormat(url: URL) -> DocumentFormat? {
        if let direct = DocumentFormat.from(url: url) {
            return direct
        }

        // Sniff header magic bytes
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }

        guard let headerData = try? handle.read(upToCount: 16), !headerData.isEmpty else { return nil }

        // PDF magic bytes: %PDF-
        if headerData.count >= 4,
           headerData.starts(with: [0x25, 0x50, 0x44, 0x46]) {
            return .pdf
        }

        // PNG: 89 50 4E 47 0D 0A 1A 0A
        if headerData.count >= 8,
           headerData.starts(with: [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]) {
            return .png
        }

        // JPEG: FF D8 FF
        if headerData.count >= 3,
           headerData[0] == 0xFF && headerData[1] == 0xD8 && headerData[2] == 0xFF {
            return .jpeg
        }

        // TIFF: 49 49 2A 00 (little endian) or 4D 4D 00 2A (big endian)
        if headerData.count >= 4,
           (headerData[0] == 0x49 && headerData[1] == 0x49 && headerData[2] == 0x2A && headerData[3] == 0x00) ||
           (headerData[0] == 0x4D && headerData[1] == 0x4D && headerData[2] == 0x00 && headerData[3] == 0x2A) {
            return .tiff
        }

        return nil
    }

    /// Recommends tools suited for the given files.
    public static func recommendedTools(for urls: [URL]) -> [ToolDefinition] {
        guard let firstURL = urls.first, let format = detectFormat(url: firstURL) else {
            return Array(ToolCatalog.allTools.prefix(4))
        }

        if urls.count > 1 {
            if format.category == .image {
                return ToolCatalog.allTools.filter { $0.id == "image.toPdf" || $0.id == "batch.process" }
            } else if format == .pdf {
                return ToolCatalog.allTools.filter { $0.id == "pdf.merge" || $0.id == "batch.process" }
            } else {
                return ToolCatalog.allTools.filter { $0.id == "batch.process" }
            }
        }

        switch format.category {
        case .pdf:
            return ToolCatalog.allTools.filter {
                $0.id == "pdf.organizer" || $0.id == "pdf.compress" || $0.id == "pdf.split" || $0.id == "pdf.watermark"
            }
        case .word:
            return ToolCatalog.allTools.filter { $0.id == "office.word" }
        case .presentation:
            return ToolCatalog.allTools.filter { $0.id == "office.powerpoint" }
        case .spreadsheet:
            return ToolCatalog.allTools.filter { $0.id == "office.excel" }
        case .image:
            return ToolCatalog.allTools.filter { $0.id == "image.toPdf" || $0.id == "ocr.text" || $0.id == "image.converter" }
        case .text:
            return ToolCatalog.allTools.filter { $0.id == "batch.process" }
        }
    }
}

