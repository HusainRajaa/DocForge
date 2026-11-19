import Foundation

public final class ImageEngine: DocumentConverter, Sendable {
    public static let shared = ImageEngine()

    public let engineName = "ImageEngine"

    public let supportedInputFormats: [DocumentFormat] = [
        .png, .jpg, .jpeg, .heic, .webp, .tiff, .bmp, .gif
    ]

    public let supportedOutputFormats: [DocumentFormat] = [
        .pdf, .png, .jpg, .jpeg, .heic, .tiff, .bmp
    ]

    public init() {}

    public func convert(
        input: URL,
        output: URL,
        progressHandler: (@Sendable (Double) -> Void)? = nil
    ) async throws -> URL {
        guard DocumentFormat.from(url: input) != nil,
              let outputFormat = DocumentFormat.from(url: output) else {
            throw DocForgeError.unsupportedConversion(from: .png, to: .pdf)
        }

        progressHandler?(0.2)

        if outputFormat == .pdf {
            // Image to PDF
            let options = ImageToPDFOptions()
            try ImageToPDFBuilder.shared.buildPDF(
                imageURLs: [input],
                options: options,
                outputURL: output,
                progressHandler: progressHandler
            )
            return output
        } else {
            // Image to Image format conversion
            let options = ImageProcessingOptions(
                targetFormat: outputFormat,
                quality: 0.90
            )
            try ImageOptimizer.shared.processImage(
                inputURL: input,
                options: options,
                outputURL: output
            )
            progressHandler?(1.0)
            return output
        }
    }
}

