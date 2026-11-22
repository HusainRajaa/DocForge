import Foundation
import Vision
import CoreGraphics
import PDFKit
import AppKit

public struct OCRLine: Identifiable, Sendable {
    public let id = UUID()
    public let text: String
    public let confidence: Float
    public let boundingBox: CGRect // Normalized 0..1 (Vision coordinates: lower-left origin)
}

public struct OCRResult: Sendable {
    public let fullText: String
    public let lines: [OCRLine]
    public let averageConfidence: Float
}

public final class OCREngine: DocumentConverter, @unchecked Sendable {
    public static let shared = OCREngine()

    public let engineName = "OCREngine"
    public let supportedInputFormats: [DocumentFormat] = [.png, .jpg, .jpeg, .heic, .tiff, .bmp, .pdf]
    public let supportedOutputFormats: [DocumentFormat] = [.txt, .pdf]

    public init() {}

    public func convert(
        input: URL,
        output: URL,
        progressHandler: (@Sendable (Double) -> Void)? = nil
    ) async throws -> URL {
        guard let outputFormat = DocumentFormat.from(url: output) else {
            throw DocForgeError.unsupportedConversion(from: .png, to: .txt)
        }

        progressHandler?(0.1)

        if outputFormat == .txt {
            let text: String
            if input.pathExtension.lowercased() == "pdf" {
                text = try await recognizePDFText(pdfURL: input, progressHandler: progressHandler)
            } else {
                let result = try await recognizeImageText(imageURL: input)
                text = result.fullText
            }
            try text.write(to: output, atomically: true, encoding: .utf8)
            progressHandler?(1.0)
            return output
        } else if outputFormat == .pdf {
            // Searchable PDF
            try await SearchablePDFBuilder.shared.createSearchablePDF(
                inputURL: input,
                outputURL: output,
                progressHandler: progressHandler
            )
            return output
        } else {
            throw DocForgeError.unsupportedConversion(from: .png, to: outputFormat)
        }
    }

    /// Performs OCR on a single image file URL.
    public func recognizeImageText(imageURL: URL) async throws -> OCRResult {
        guard let image = NSImage(contentsOf: imageURL),
              let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw DocForgeError.invalidDocument("Could not decode image at \(imageURL.lastPathComponent)")
        }

        return try await recognizeCGImage(cgImage: cgImage)
    }

    /// Performs OCR on a CGImage.
    public func recognizeCGImage(cgImage: CGImage) async throws -> OCRResult {
        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error = error {
                    continuation.resume(throwing: DocForgeError.ocrRecognitionFailed(error.localizedDescription))
                    return
                }

                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: OCRResult(fullText: "", lines: [], averageConfidence: 1.0))
                    return
                }

                // Sort observations top-to-bottom (in Vision coordinates, y=1 is top, y=0 is bottom)
                // When lines have similar y (within 0.02), sort left-to-right (x ascending)
                let sorted = observations.sorted { obs1, obs2 in
                    let yDiff = abs(obs1.boundingBox.midY - obs2.boundingBox.midY)
                    if yDiff < 0.02 {
                        return obs1.boundingBox.minX < obs2.boundingBox.minX
                    }
                    return obs1.boundingBox.midY > obs2.boundingBox.midY
                }

                var lines: [OCRLine] = []
                var textBlocks: [String] = []
                var totalConfidence: Float = 0.0

                for obs in sorted {
                    guard let candidate = obs.topCandidates(1).first else { continue }
                    let line = OCRLine(
                        text: candidate.string,
                        confidence: candidate.confidence,
                        boundingBox: obs.boundingBox
                    )
                    lines.append(line)
                    textBlocks.append(candidate.string)
                    totalConfidence += candidate.confidence
                }

                let fullText = textBlocks.joined(separator: "\n")
                let avgConfidence = lines.isEmpty ? 1.0 : (totalConfidence / Float(lines.count))

                continuation.resume(returning: OCRResult(
                    fullText: fullText,
                    lines: lines,
                    averageConfidence: avgConfidence
                ))
            }

            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.automaticallyDetectsLanguage = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: DocForgeError.ocrRecognitionFailed(error.localizedDescription))
            }
        }
    }

    /// Recognizes text from all pages of a PDF document using OCR.
    public func recognizePDFText(
        pdfURL: URL,
        progressHandler: (@Sendable (Double) -> Void)? = nil
    ) async throws -> String {
        guard let doc = PDFDocument(url: pdfURL) else {
            throw DocForgeError.invalidDocument("Could not open PDF at \(pdfURL.lastPathComponent)")
        }

        var aggregatedText = ""
        let totalPages = doc.pageCount

        for i in 0..<totalPages {
            guard let page = doc.page(at: i) else { continue }
            let mediaBox = page.bounds(for: .mediaBox)

            // Render page at 150 DPI for OCR
            let scaleFactor: CGFloat = 150.0 / 72.0
            let pixelW = max(Int(mediaBox.width * scaleFactor), 1)
            let pixelH = max(Int(mediaBox.height * scaleFactor), 1)

            let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil,
                pixelsWide: pixelW,
                pixelsHigh: pixelH,
                bitsPerSample: 8,
                samplesPerPixel: 4,
                hasAlpha: false,
                isPlanar: false,
                colorSpaceName: .deviceRGB,
                bytesPerRow: 0,
                bitsPerPixel: 0
            )

            if let rep = rep {
                rep.size = mediaBox.size
                NSGraphicsContext.saveGraphicsState()
                let ctx = NSGraphicsContext(bitmapImageRep: rep)
                NSGraphicsContext.current = ctx
                NSColor.white.setFill()
                CGRect(origin: .zero, size: mediaBox.size).fill()
                page.draw(with: .mediaBox, to: ctx!.cgContext)
                NSGraphicsContext.restoreGraphicsState()

                if let cgImage = rep.cgImage {
                    let pageOCR = try await recognizeCGImage(cgImage: cgImage)
                    aggregatedText += "--- Page \(i + 1) ---\n\n"
                    aggregatedText += pageOCR.fullText
                    aggregatedText += "\n\n"
                }
            }

            progressHandler?(Double(i + 1) / Double(totalPages))
        }

        return aggregatedText
    }
}

