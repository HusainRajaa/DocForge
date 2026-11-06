import Foundation
import CoreGraphics

public enum PageSizePreset: String, CaseIterable, Sendable, Identifiable {
    case a4 = "A4 (210 × 297 mm)"
    case letter = "US Letter (8.5 × 11 in)"
    case a3 = "A3 (297 × 420 mm)"
    case fitToImage = "Fit to Image Size"

    public var id: String { rawValue }

    public var dimensions: CGSize {
        switch self {
        case .a4: return CGSize(width: 595.28, height: 841.89) // 72 pt/in
        case .letter: return CGSize(width: 612.0, height: 792.0)
        case .a3: return CGSize(width: 841.89, height: 1190.55)
        case .fitToImage: return .zero
        }
    }
}

public enum PageOrientation: String, CaseIterable, Sendable, Identifiable {
    case auto = "Auto (Match Image)"
    case portrait = "Portrait"
    case landscape = "Landscape"

    public var id: String { rawValue }
}

public enum PageMargin: String, CaseIterable, Sendable, Identifiable {
    case none = "None (0 pt)"
    case small = "Small (18 pt)"
    case normal = "Normal (36 pt)"
    case large = "Large (54 pt)"

    public var id: String { rawValue }

    public var points: CGFloat {
        switch self {
        case .none: return 0
        case .small: return 18
        case .normal: return 36
        case .large: return 54
        }
    }
}

public enum ImageFitMode: String, CaseIterable, Sendable, Identifiable {
    case fit = "Fit (Keep Aspect Ratio)"
    case fill = "Fill (Crop to Bounds)"
    case stretch = "Stretch to Bounds"

    public var id: String { rawValue }
}

public struct ImageToPDFOptions: Sendable {
    public var pageSize: PageSizePreset
    public var orientation: PageOrientation
    public var margin: PageMargin
    public var fitMode: ImageFitMode
    public var compressionQuality: CGFloat // 0.1 to 1.0

    public init(
        pageSize: PageSizePreset = .a4,
        orientation: PageOrientation = .auto,
        margin: PageMargin = .small,
        fitMode: ImageFitMode = .fit,
        compressionQuality: CGFloat = 0.85
    ) {
        self.pageSize = pageSize
        self.orientation = orientation
        self.margin = margin
        self.fitMode = fitMode
        self.compressionQuality = compressionQuality
    }
}

public struct ImageProcessingOptions: Sendable {
    public var targetFormat: DocumentFormat
    public var quality: CGFloat // 0.1 to 1.0
    public var resizeWidth: CGFloat?
    public var resizeHeight: CGFloat?
    public var preserveAspectRatio: Bool
    public var rotationDegrees: CGFloat

    public init(
        targetFormat: DocumentFormat = .png,
        quality: CGFloat = 0.85,
        resizeWidth: CGFloat? = nil,
        resizeHeight: CGFloat? = nil,
        preserveAspectRatio: Bool = true,
        rotationDegrees: CGFloat = 0
    ) {
        self.targetFormat = targetFormat
        self.quality = quality
        self.resizeWidth = resizeWidth
        self.resizeHeight = resizeHeight
        self.preserveAspectRatio = preserveAspectRatio
        self.rotationDegrees = rotationDegrees
    }
}

