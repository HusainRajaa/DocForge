import Foundation

/// Defines an individual tool or feature available in DocForge.
public struct ToolDefinition: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let description: String
    public let category: ToolCategory
    public let iconName: String
    public let keywords: [String]
    public let supportedInputs: [DocumentFormat]
    public let badge: String?
    public let isPopular: Bool

    public init(
        id: String,
        title: String,
        subtitle: String,
        description: String,
        category: ToolCategory,
        iconName: String,
        keywords: [String],
        supportedInputs: [DocumentFormat],
        badge: String? = nil,
        isPopular: Bool = false
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.description = description
        self.category = category
        self.iconName = iconName
        self.keywords = keywords
        self.supportedInputs = supportedInputs
        self.badge = badge
        self.isPopular = isPopular
    }
}

public enum ToolCategory: String, CaseIterable, Codable, Sendable, Identifiable {
    case pdf = "PDF Tools"
    case office = "Office & Docs"
    case images = "Image Converter"
    case ocr = "OCR & Extraction"
    case batch = "Batch Processing"

    public var id: String { rawValue }

    public var iconName: String {
        switch self {
        case .pdf: return "doc.richtext"
        case .office: return "briefcase.fill"
        case .images: return "photo.stack.fill"
        case .ocr: return "text.viewfinder"
        case .batch: return "square.stack.3d.up.fill"
        }
    }
}

/// Catalog of all tools in DocForge.
public enum ToolCatalog {
    public static let allTools: [ToolDefinition] = [
        // PDF Tools
        ToolDefinition(
            id: "pdf.merge",
            title: "Merge PDF",
            subtitle: "Combine multiple PDFs into one",
            description: "Merge multiple PDF documents in any custom order into a single unified file.",
            category: .pdf,
            iconName: "plus.rectangle.on.rectangle",
            keywords: ["merge", "combine", "join", "concatenate", "pdf", "unify"],
            supportedInputs: [.pdf],
            badge: "Popular",
            isPopular: true
        ),
        ToolDefinition(
            id: "pdf.split",
            title: "Split PDF",
            subtitle: "Divide a PDF into separate files",
            description: "Extract specific page ranges, split into single pages, or burst by chapters.",
            category: .pdf,
            iconName: "scissors",
            keywords: ["split", "cut", "divide", "separate", "pages", "pdf", "burst"],
            supportedInputs: [.pdf],
            isPopular: true
        ),
        ToolDefinition(
            id: "pdf.organizer",
            title: "Page Organizer",
            subtitle: "Reorder, rotate, delete & duplicate pages",
            description: "Interactive visual thumbnail grid to drag, rotate, delete, duplicate, or extract pages.",
            category: .pdf,
            iconName: "square.grid.2x2",
            keywords: ["organize", "reorder", "rotate", "delete", "thumbnail", "grid", "duplicate", "extract"],
            supportedInputs: [.pdf],
            badge: "Interactive",
            isPopular: true
        ),
        ToolDefinition(
            id: "pdf.compress",
            title: "Compress PDF",
            subtitle: "Reduce file size while keeping quality",
            description: "Optimize PDF structure and compress embedded images to significantly reduce file size.",
            category: .pdf,
            iconName: "arrow.down.right.and.arrow.up.left",
            keywords: ["compress", "reduce", "shrink", "optimize", "size", "smaller"],
            supportedInputs: [.pdf],
            badge: "Essential",
            isPopular: true
        ),
        ToolDefinition(
            id: "pdf.watermark",
            title: "Watermark & Numbers",
            subtitle: "Add text, image watermarks & page numbers",
            description: "Apply custom text or logo watermarks, headers, footers, and page numbers with precise styling.",
            category: .pdf,
            iconName: "shield.lefthalf.filled",
            keywords: ["watermark", "stamp", "numbers", "header", "footer", "page numbers", "logo"],
            supportedInputs: [.pdf]
        ),
        ToolDefinition(
            id: "pdf.security",
            title: "Protect & Unlock",
            subtitle: "Set password encryption or remove it",
            description: "Encrypt PDFs with password protection or safely decrypt password-known documents.",
            category: .pdf,
            iconName: "lock.fill",
            keywords: ["password", "protect", "encrypt", "decrypt", "unlock", "security"],
            supportedInputs: [.pdf]
        ),
        ToolDefinition(
            id: "pdf.metadata",
            title: "PDF Metadata",
            subtitle: "Inspect and edit author, title & keywords",
            description: "View and update metadata fields such as Title, Author, Subject, and Producer.",
            category: .pdf,
            iconName: "info.circle",
            keywords: ["metadata", "author", "title", "subject", "properties", "tags"],
            supportedInputs: [.pdf]
        ),
        ToolDefinition(
            id: "pdf.compare",
            title: "Compare PDFs",
            subtitle: "Find differences between two PDF versions",
            description: "Compare two PDF documents side byby-side to highlight page counts and text modifications.",
            category: .pdf,
            iconName: "square.split.2x1",
            keywords: ["compare", "diff", "difference", "version", "inspect"],
            supportedInputs: [.pdf]
        ),

        // Office Tools
        ToolDefinition(
            id: "office.word",
            title: "Word to PDF",
            subtitle: "Convert DOCX, DOC, ODT, RTF to PDF",
            description: "Locally convert Microsoft Word, OpenDocument, and Rich Text documents to high-fidelity PDF.",
            category: .office,
            iconName: "doc.text.fill",
            keywords: ["word", "docx", "doc", "odt", "rtf", "office", "convert"],
            supportedInputs: [.docx, .doc, .odt, .rtf, .txt],
            badge: "Office",
            isPopular: true
        ),
        ToolDefinition(
            id: "office.powerpoint",
            title: "PowerPoint to PDF",
            subtitle: "Convert PPTX, PPT, ODP to PDF & slides",
            description: "Convert presentations to PDF or slide images locally while preserving layout and dimensions.",
            category: .office,
            iconName: "play.rectangle.fill",
            keywords: ["powerpoint", "pptx", "ppt", "odp", "slides", "presentation"],
            supportedInputs: [.pptx, .ppt, .odp]
        ),
        ToolDefinition(
            id: "office.excel",
            title: "Excel to PDF & CSV",
            subtitle: "Convert XLSX, XLS, ODS to PDF / CSV",
            description: "Transform spreadsheets to cleanly formatted PDF tables or comma-separated CSV files.",
            category: .office,
            iconName: "tablecells.fill",
            keywords: ["excel", "xlsx", "xls", "ods", "csv", "sheets", "spreadsheet"],
            supportedInputs: [.xlsx, .xls, .ods, .csv]
        ),

        // Image Tools
        ToolDefinition(
            id: "image.toPdf",
            title: "Images to PDF",
            subtitle: "Combine PNG, JPG, HEIC into PDF",
            description: "Convert single or multiple images into a beautifully formatted PDF with custom margins & sizes.",
            category: .images,
            iconName: "photo.on.rectangle.angled",
            keywords: ["image to pdf", "jpg to pdf", "png to pdf", "heic to pdf", "photo to pdf"],
            supportedInputs: [.png, .jpg, .jpeg, .heic, .webp, .tiff, .bmp],
            badge: "Popular",
            isPopular: true
        ),
        ToolDefinition(
            id: "image.converter",
            title: "Image Converter",
            subtitle: "Convert between JPG, PNG, WEBP, HEIC",
            description: "Batch convert, resize, rotate, and compress images with complete offline privacy.",
            category: .images,
            iconName: "photo.stack",
            keywords: ["convert image", "png to jpg", "heic to jpg", "webp", "resize", "quality", "compress"],
            supportedInputs: [.png, .jpg, .jpeg, .heic, .webp, .tiff, .bmp]
        ),
        ToolDefinition(
            id: "pdf.toImage",
            title: "PDF to Images",
            subtitle: "Export PDF pages as PNG, JPG, or TIFF",
            description: "Render high-resolution PNG, JPEG, or TIFF images from all or selected PDF pages at up to 300 DPI.",
            category: .images,
            iconName: "arrow.triangle.2.circlepath.doc.on.clipboard",
            keywords: ["pdf to image", "pdf to png", "pdf to jpg", "pdf to tiff", "export pages"],
            supportedInputs: [.pdf]
        ),

        // OCR & Extraction
        ToolDefinition(
            id: "ocr.text",
            title: "OCR Text Extractor",
            subtitle: "Extract text from images & scanned PDFs",
            description: "Offline Apple Vision OCR for printed and handwritten text with live editing and export.",
            category: .ocr,
            iconName: "text.viewfinder",
            keywords: ["ocr", "vision", "recognize", "scan", "extract text", "handwriting", "image to text"],
            supportedInputs: [.png, .jpg, .jpeg, .heic, .tiff, .pdf],
            badge: "Vision AI",
            isPopular: true
        ),
        ToolDefinition(
            id: "ocr.searchablePdf",
            title: "Searchable PDF",
            subtitle: "Convert scans to searchable PDFs",
            description: "Embed an invisible selectable text layer onto scanned PDF pages so text can be searched and copied.",
            category: .ocr,
            iconName: "doc.badge.gearshape",
            keywords: ["searchable pdf", "ocr pdf", "selectable text", "searchable scan"],
            supportedInputs: [.pdf, .png, .jpg, .jpeg]
        ),

        // Batch Processing
        ToolDefinition(
            id: "batch.process",
            title: "Batch Processing",
            subtitle: "Convert or compress multiple files in bulk",
            description: "Apply conversions, compressions, or OCR across dozens of files simultaneously with progress tracking.",
            category: .batch,
            iconName: "square.stack.3d.up.fill",
            keywords: ["batch", "bulk", "multi", "queue", "mass conversion"],
            supportedInputs: DocumentFormat.allCases,
            badge: "Power Tool",
            isPopular: true
        )
    ]
}

