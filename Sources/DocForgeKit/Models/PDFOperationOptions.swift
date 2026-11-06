import Foundation
import CoreGraphics

// MARK: - PDF Options

public enum PDFCompressionLevel: String, CaseIterable, Sendable, Identifiable {
    case low = "Low (Maximum Quality)"
    case medium = "Medium (Balanced)"
    case high = "High (Smallest Size)"

    public var id: String { rawValue }

    public var imageQuality: CGFloat {
        switch self {
        case .low: return 0.85
        case .medium: return 0.60
        case .high: return 0.35
        }
    }

    public var maxResolutionDPI: CGFloat {
        switch self {
        case .low: return 200.0
        case .medium: return 144.0
        case .high: return 96.0
        }
    }
}

public struct PDFWatermarkOptions: Sendable {
    public enum WatermarkType: Sendable {
        case text(String)
        case image(URL)
    }

    public var type: WatermarkType
    public var fontSize: CGFloat
    public var opacity: CGFloat
    public var rotationDegrees: CGFloat
    public var red: CGFloat
    public var green: CGFloat
    public var blue: CGFloat

    public init(
        type: WatermarkType = .text("CONFIDENTIAL"),
        fontSize: CGFloat = 48,
        opacity: CGFloat = 0.25,
        rotationDegrees: CGFloat = 45,
        red: CGFloat = 0.5,
        green: CGFloat = 0.5,
        blue: CGFloat = 0.5
    ) {
        self.type = type
        self.fontSize = fontSize
        self.opacity = opacity
        self.rotationDegrees = rotationDegrees
        self.red = red
        self.green = green
        self.blue = blue
    }
}

public struct PDFPageNumberOptions: Sendable {
    public enum Position: String, CaseIterable, Sendable {
        case bottomCenter = "Bottom Center"
        case bottomRight = "Bottom Right"
        case topCenter = "Top Center"
        case topRight = "Top Right"
    }

    public var position: Position
    public var formatString: String // e.g. "Page {n} of {total}" or "{n}"
    public var startPage: Int
    public var fontSize: CGFloat

    public init(
        position: Position = .bottomCenter,
        formatString: String = "Page {n} of {total}",
        startPage: Int = 1,
        fontSize: CGFloat = 10
    ) {
        self.position = position
        self.formatString = formatString
        self.startPage = startPage
        self.fontSize = fontSize
    }
}

public struct PDFHeaderFooterOptions: Sendable {
    public var headerLeft: String
    public var headerRight: String
    public var footerLeft: String
    public var footerRight: String
    public var fontSize: CGFloat

    public init(
        headerLeft: String = "",
        headerRight: String = "",
        footerLeft: String = "",
        footerRight: String = "",
        fontSize: CGFloat = 9
    ) {
        self.headerLeft = headerLeft
        self.headerRight = headerRight
        self.footerLeft = footerLeft
        self.footerRight = footerRight
        self.fontSize = fontSize
    }
}

public struct PDFMetadataOptions: Sendable {
    public var title: String?
    public var author: String?
    public var subject: String?
    public var keywords: [String]?
    public var creator: String?

    public init(
        title: String? = nil,
        author: String? = nil,
        subject: String? = nil,
        keywords: [String]? = nil,
        creator: String? = nil
    ) {
        self.title = title
        self.author = author
        self.subject = subject
        self.keywords = keywords
        self.creator = creator
    }
}

public enum PDFSplitMode: Sendable {
    case allPages
    case ranges(String) // e.g. "1-3, 5, 8-10"
    case everyNPages(Int)
}

