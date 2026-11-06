import Foundation
import UniformTypeIdentifiers

/// Represents supported document formats in DocForge.
public enum DocumentFormat: String, CaseIterable, Codable, Sendable, Identifiable {
    // PDF
    case pdf = "pdf"

    // Office - Word
    case docx = "docx"
    case doc = "doc"
    case odt = "odt"
    case rtf = "rtf"

    // Office - Presentation
    case pptx = "pptx"
    case ppt = "ppt"
    case odp = "odp"

    // Office - Spreadsheet
    case xlsx = "xlsx"
    case xls = "xls"
    case ods = "ods"
    case csv = "csv"

    // Images
    case png = "png"
    case jpg = "jpg"
    case jpeg = "jpeg"
    case heic = "heic"
    case webp = "webp"
    case tiff = "tiff"
    case bmp = "bmp"
    case gif = "gif"

    // Text & Web
    case txt = "txt"
    case html = "html"
    case md = "md"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .pdf: return "PDF Document"
        case .docx: return "Word Document (.docx)"
        case .doc: return "Word 97-2004 (.doc)"
        case .odt: return "OpenDocument Text (.odt)"
        case .rtf: return "Rich Text Format (.rtf)"
        case .pptx: return "PowerPoint Presentation (.pptx)"
        case .ppt: return "PowerPoint 97-2004 (.ppt)"
        case .odp: return "OpenDocument Presentation (.odp)"
        case .xlsx: return "Excel Spreadsheet (.xlsx)"
        case .xls: return "Excel 97-2004 (.xls)"
        case .ods: return "OpenDocument Spreadsheet (.ods)"
        case .csv: return "CSV Delimited (.csv)"
        case .png: return "PNG Image"
        case .jpg, .jpeg: return "JPEG Image"
        case .heic: return "HEIC Image"
        case .webp: return "WebP Image"
        case .tiff: return "TIFF Image"
        case .bmp: return "Bitmap Image (.bmp)"
        case .gif: return "GIF Image"
        case .txt: return "Plain Text (.txt)"
        case .html: return "HTML Document (.html)"
        case .md: return "Markdown (.md)"
        }
    }

    public var fileExtension: String {
        return rawValue
    }

    public var category: FormatCategory {
        switch self {
        case .pdf:
            return .pdf
        case .docx, .doc, .odt, .rtf:
            return .word
        case .pptx, .ppt, .odp:
            return .presentation
        case .xlsx, .xls, .ods, .csv:
            return .spreadsheet
        case .png, .jpg, .jpeg, .heic, .webp, .tiff, .bmp, .gif:
            return .image
        case .txt, .html, .md:
            return .text
        }
    }

    public var iconName: String {
        switch category {
        case .pdf: return "doc.richtext.fill"
        case .word: return "doc.text.fill"
        case .presentation: return "play.rectangle.fill"
        case .spreadsheet: return "tablecells.fill"
        case .image: return "photo.fill"
        case .text: return "text.alignleft"
        }
    }

    public var uniformType: UTType? {
        switch self {
        case .pdf: return .pdf
        case .docx: return UTType("org.openxmlformats.wordprocessingml.document")
        case .doc: return UTType("com.microsoft.word.doc")
        case .odt: return UTType("org.oasis-open.opendocument.text")
        case .rtf: return .rtf
        case .pptx: return UTType("org.openxmlformats.presentationml.presentation")
        case .ppt: return UTType("com.microsoft.powerpoint.ppt")
        case .odp: return UTType("org.oasis-open.opendocument.presentation")
        case .xlsx: return UTType("org.openxmlformats.spreadsheetml.sheet")
        case .xls: return UTType("com.microsoft.excel.xls")
        case .ods: return UTType("org.oasis-open.opendocument.spreadsheet")
        case .csv: return .commaSeparatedText
        case .png: return .png
        case .jpg, .jpeg: return .jpeg
        case .heic: return .heic
        case .webp: return UTType("org.webmproject.webp")
        case .tiff: return .tiff
        case .bmp: return .bmp
        case .gif: return .gif
        case .txt: return .plainText
        case .html: return .html
        case .md: return UTType("net.daringfireball.markdown")
        }
    }

    public static func from(url: URL) -> DocumentFormat? {
        let ext = url.pathExtension.lowercased()
        if ext == "jpeg" { return .jpeg }
        if ext == "jpg" { return .jpg }
        return DocumentFormat(rawValue: ext)
    }

    public static func from(extension ext: String) -> DocumentFormat? {
        let clean = ext.trimmingCharacters(in: CharacterSet(charactersIn: ".")).lowercased()
        if clean == "jpeg" { return .jpeg }
        return DocumentFormat(rawValue: clean)
    }
}

public enum FormatCategory: String, CaseIterable, Codable, Sendable {
    case pdf = "PDF"
    case word = "Word & Docs"
    case presentation = "Presentations"
    case spreadsheet = "Spreadsheets"
    case image = "Images"
    case text = "Text & Web"

    public var iconName: String {
        switch self {
        case .pdf: return "doc.richtext"
        case .word: return "doc.text"
        case .presentation: return "play.rectangle"
        case .spreadsheet: return "tablecells"
        case .image: return "photo.on.rectangle"
        case .text: return "text.quote"
        }
    }
}

