import SwiftUI
import AppKit
import DocForgeKit

@MainActor
public final class ImageViewModel: ObservableObject {
    @Published public var selectedImages: [DocumentFile] = []
    @Published public var status: ProcessingStatus = .idle
    @Published public var outputURL: URL?

    // Image to PDF Options
    @Published public var pageSizePreset: PageSizePreset = .a4
    @Published public var pageOrientation: PageOrientation = .auto
    @Published public var pageMargin: PageMargin = .small
    @Published public var imageFitMode: ImageFitMode = .fit
    @Published public var pdfCompressionQuality: Double = 0.85
    @Published public var customOutputName: String = "Images.pdf"

    // Image Format Conversion Options
    @Published public var targetImageFormat: DocumentFormat = .png
    @Published public var imageQuality: Double = 0.85
    @Published public var resizeWidthText: String = ""
    @Published public var resizeHeightText: String = ""
    @Published public var rotationAngle: Double = 0
    @Published public var inspectedMetadata: ImageMetadata?

    public init() {}

    public func addImages(_ urls: [URL]) {
        for url in urls {
            let file = DocumentFile(url: url)
            if file.format?.category == .image {
                selectedImages.append(file)
            }
        }
        if let first = selectedImages.first {
            inspect(url: first.url)
        }
    }

    public func removeImage(at index: Int) {
        guard index >= 0 && index < selectedImages.count else { return }
        selectedImages.remove(at: index)
    }

    public func inspect(url: URL) {
        inspectedMetadata = try? ImageOptimizer.shared.inspectMetadata(at: url)
    }

    public func convertImagesToPDF() {
        guard !selectedImages.isEmpty else { return }
        status = .processing(progress: 0.1, message: "Creating PDF from images...")

        let imageURLs = selectedImages.map { $0.url }
        let outDir = SettingsService.shared.defaultOutputDirectory
        let filename = customOutputName.isEmpty ? "Images.pdf" : customOutputName
        let targetURL = FileManagerService.shared.nonConflictingURL(for: filename, in: outDir)

        let options = ImageToPDFOptions(
            pageSize: pageSizePreset,
            orientation: pageOrientation,
            margin: pageMargin,
            fitMode: imageFitMode,
            compressionQuality: CGFloat(pdfCompressionQuality)
        )

        Task {
            do {
                try ImageToPDFBuilder.shared.buildPDF(
                    imageURLs: imageURLs,
                    options: options,
                    outputURL: targetURL
                ) { prog in
                    Task { @MainActor in
                        self.status = .processing(progress: prog, message: "Rendering page (\(prog.formattedPercent))...")
                    }
                }
                HistoryService.shared.record(toolName: "Images to PDF", inputURL: imageURLs[0], outputURL: targetURL)
                outputURL = targetURL
                status = .completed(outputURLs: [targetURL])
            } catch {
                status = .failed(error: error.localizedDescription)
            }
        }
    }

    public func convertSingleImageFormat() {
        guard let first = selectedImages.first else { return }
        status = .processing(progress: 0.2, message: "Processing image...")

        let outDir = SettingsService.shared.defaultOutputDirectory
        let baseName = first.url.deletingPathExtension().lastPathComponent
        let targetURL = FileManagerService.shared.nonConflictingURL(for: "\(baseName).\(targetImageFormat.fileExtension)", in: outDir)

        let w = Double(resizeWidthText).map { CGFloat($0) }
        let h = Double(resizeHeightText).map { CGFloat($0) }

        let options = ImageProcessingOptions(
            targetFormat: targetImageFormat,
            quality: CGFloat(imageQuality),
            resizeWidth: w,
            resizeHeight: h,
            preserveAspectRatio: true,
            rotationDegrees: CGFloat(rotationAngle)
        )

        Task {
            do {
                try ImageOptimizer.shared.processImage(inputURL: first.url, options: options, outputURL: targetURL)
                HistoryService.shared.record(toolName: "Convert Image", inputURL: first.url, outputURL: targetURL)
                outputURL = targetURL
                status = .completed(outputURLs: [targetURL])
            } catch {
                status = .failed(error: error.localizedDescription)
            }
        }
    }
}

