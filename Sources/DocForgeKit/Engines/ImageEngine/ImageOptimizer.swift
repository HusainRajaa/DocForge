import Foundation
import CoreGraphics
import ImageIO
import AppKit

public struct ImageMetadata: Sendable {
    public let width: Int
    public let height: Int
    public let colorSpace: String
    public let format: String
    public let dpiWidth: Double?
    public let dpiHeight: Double?
    public let exifProperties: [String: String]

    public var dimensionsString: String {
        "\(width) × \(height) px"
    }
}

public final class ImageOptimizer: Sendable {
    public static let shared = ImageOptimizer()

    public init() {}

    /// Inspects image metadata without loading the entire uncompressed bitmap into memory.
    public func inspectMetadata(at url: URL) throws -> ImageMetadata {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            throw DocForgeError.invalidDocument("Could not read image metadata from \(url.lastPathComponent)")
        }

        guard let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] else {
            throw DocForgeError.invalidDocument("No image properties found.")
        }

        let width = properties[kCGImagePropertyPixelWidth] as? Int ?? 0
        let height = properties[kCGImagePropertyPixelHeight] as? Int ?? 0
        let colorModel = properties[kCGImagePropertyColorModel] as? String ?? "RGB"
        let dpiWidth = properties[kCGImagePropertyDPIWidth] as? Double
        let dpiHeight = properties[kCGImagePropertyDPIHeight] as? Double

        var exifDict: [String: String] = [:]
        if let exif = properties[kCGImagePropertyExifDictionary] as? [CFString: Any] {
            for (key, val) in exif {
                exifDict[String(key)] = "\(val)"
            }
        }

        return ImageMetadata(
            width: width,
            height: height,
            colorSpace: colorModel,
            format: url.pathExtension.uppercased(),
            dpiWidth: dpiWidth,
            dpiHeight: dpiHeight,
            exifProperties: exifDict
        )
    }

    /// Resizes, converts format, compresses, or rotates an image using CoreGraphics & ImageIO.
    public func processImage(
        inputURL: URL,
        options: ImageProcessingOptions,
        outputURL: URL
    ) throws {
        guard let source = CGImageSourceCreateWithURL(inputURL as CFURL, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            throw DocForgeError.invalidDocument("Could not decode image at \(inputURL.lastPathComponent)")
        }

        let origWidth = CGFloat(cgImage.width)
        let origHeight = CGFloat(cgImage.height)

        // Calculate Target Dimensions
        var targetWidth = origWidth
        var targetHeight = origHeight

        if let reqW = options.resizeWidth, let reqH = options.resizeHeight {
            if options.preserveAspectRatio {
                let scale = min(reqW / origWidth, reqH / origHeight)
                targetWidth = round(origWidth * scale)
                targetHeight = round(origHeight * scale)
            } else {
                targetWidth = reqW
                targetHeight = reqH
            }
        } else if let reqW = options.resizeWidth {
            let scale = reqW / origWidth
            targetWidth = reqW
            targetHeight = round(origHeight * scale)
        } else if let reqH = options.resizeHeight {
            let scale = reqH / origHeight
            targetWidth = round(origWidth * scale)
            targetHeight = reqH
        }

        targetWidth = max(targetWidth, 1)
        targetHeight = max(targetHeight, 1)

        // Destination UTI
        let destinationUTI: CFString
        switch options.targetFormat {
        case .png: destinationUTI = "public.png" as CFString
        case .jpg, .jpeg: destinationUTI = "public.jpeg" as CFString
        case .heic: destinationUTI = "public.heic" as CFString
        case .tiff: destinationUTI = "public.tiff" as CFString
        case .bmp: destinationUTI = "com.microsoft.bmp" as CFString
        default: destinationUTI = "public.png" as CFString
        }

        guard let destination = CGImageDestinationCreateWithURL(outputURL as CFURL, destinationUTI, 1, nil) else {
            throw DocForgeError.writeFailed(outputURL, underlying: "Unable to create image destination.")
        }

        // Render resized/rotated CGImage
        let bitsPerComponent = 8
        let bytesPerRow = 4 * Int(targetWidth)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue

        guard let context = CGContext(
            data: nil,
            width: Int(targetWidth),
            height: Int(targetHeight),
            bitsPerComponent: bitsPerComponent,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else {
            throw DocForgeError.invalidDocument("Could not allocate graphics context for image processing.")
        }

        context.interpolationQuality = .high

        // Rotation
        if options.rotationDegrees != 0 {
            context.translateBy(x: targetWidth / 2.0, y: targetHeight / 2.0)
            context.rotate(by: options.rotationDegrees * .pi / 180.0)
            context.translateBy(x: -targetWidth / 2.0, y: -targetHeight / 2.0)
        }

        // Fill background if format has no alpha
        if options.targetFormat == .jpg || options.targetFormat == .jpeg {
            context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
            context.fill(CGRect(x: 0, y: 0, width: targetWidth, height: targetHeight))
        }

        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: targetWidth, height: targetHeight))

        guard let processedCGImage = context.makeImage() else {
            throw DocForgeError.invalidDocument("Failed to generate processed image.")
        }

        let writeOptions: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: options.quality
        ]

        CGImageDestinationAddImage(destination, processedCGImage, writeOptions as CFDictionary)

        guard CGImageDestinationFinalize(destination) else {
            throw DocForgeError.writeFailed(outputURL, underlying: "Image destination finalize failed.")
        }
    }

    /// Crops an image to a given normalized or point rectangle.
    public func cropImage(inputURL: URL, cropRect: CGRect, outputURL: URL) throws {
        guard let source = CGImageSourceCreateWithURL(inputURL as CFURL, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil),
              let croppedCGImage = cgImage.cropping(to: cropRect) else {
            throw DocForgeError.invalidDocument("Could not crop image.")
        }

        guard let destination = CGImageDestinationCreateWithURL(outputURL as CFURL, "public.png" as CFString, 1, nil) else {
            throw DocForgeError.writeFailed(outputURL, underlying: "Unable to create cropped image destination.")
        }

        CGImageDestinationAddImage(destination, croppedCGImage, nil)
        guard CGImageDestinationFinalize(destination) else {
            throw DocForgeError.writeFailed(outputURL, underlying: "Failed to save cropped image.")
        }
    }
}

