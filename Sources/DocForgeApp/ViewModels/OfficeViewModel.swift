import SwiftUI
import DocForgeKit

@MainActor
public final class OfficeViewModel: ObservableObject {
    @Published public var selectedFile: DocumentFile?
    @Published public var targetFormat: DocumentFormat = .pdf
    @Published public var availableFormats: [DocumentFormat] = [.pdf, .html, .txt]
    @Published public var status: ProcessingStatus = .idle
    @Published public var outputURL: URL?

    public init() {}

    public var isLibreOfficeAvailable: Bool {
        DependencyManager.shared.isLibreOfficeAvailable
    }

    public var libreOfficeVersion: String? {
        DependencyManager.shared.getLibreOfficeVersion()
    }

    public func setFile(_ url: URL) {
        selectedFile = DocumentFile(url: url)
        outputURL = nil
        if let fmt = selectedFile?.format {
            let targets = ConversionRegistry.shared.availableTargetFormats(for: fmt)
            availableFormats = targets.isEmpty ? [.pdf] : targets
            if let firstTarget = availableFormats.first {
                targetFormat = firstTarget
            }
        }
    }

    public func convert() {
        guard let file = selectedFile else { return }
        status = .processing(progress: 0.1, message: "Converting with Office Engine...")

        Task {
            do {
                let res = try await ConversionService.shared.convert(
                    inputURL: file.url,
                    to: targetFormat
                ) { prog in
                    Task { @MainActor in
                        self.status = .processing(progress: prog, message: "Converting (\(prog.formattedPercent))...")
                    }
                }
                outputURL = res
                status = .completed(outputURLs: [res])
            } catch {
                status = .failed(error: error.localizedDescription)
            }
        }
    }
}

