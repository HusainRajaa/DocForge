import Foundation

/// Central registry that maps document formats to the appropriate conversion engines.
public final class ConversionRegistry: @unchecked Sendable {
    public static let shared = ConversionRegistry()

    private var engines: [DocumentConverter] = []
    private let lock = NSLock()

    private init() {
        registerDefaultEngines()
    }

    private func registerDefaultEngines() {
        register(engine: PDFEngine.shared)
        register(engine: OfficeEngine.shared)
        register(engine: ImageEngine.shared)
        register(engine: TextEngine.shared)
        register(engine: OCREngine.shared)
    }

    /// Registers a custom conversion engine.
    public func register(engine: DocumentConverter) {
        lock.lock()
        defer { lock.unlock() }
        self.engines.append(engine)
    }

    /// Finds a registered converter capable of transforming input format to output format.
    public func findConverter(from input: DocumentFormat, to output: DocumentFormat) -> DocumentConverter? {
        lock.lock()
        defer { lock.unlock() }

        // First check priority engines:
        // If office format -> OfficeEngine
        if input.category == .word || input.category == .presentation || input.category == .spreadsheet {
            if let office = engines.first(where: { $0 is OfficeEngine && $0.canConvert(from: input, to: output) }) {
                return office
            }
        }

        // If image to image/pdf -> ImageEngine
        if input.category == .image && (output.category == .image || output == .pdf) {
            if let img = engines.first(where: { $0 is ImageEngine && $0.canConvert(from: input, to: output) }) {
                return img
            }
        }

        // General match
        for engine in engines {
            if engine.canConvert(from: input, to: output) {
                return engine
            }
        }
        return nil
    }

    /// Returns all available destination formats for a given input format.
    public func availableTargetFormats(for input: DocumentFormat) -> [DocumentFormat] {
        lock.lock()
        defer { lock.unlock() }

        var targets = Set<DocumentFormat>()
        for engine in engines {
            if engine.supportedInputFormats.contains(input) {
                for out in engine.supportedOutputFormats where out != input {
                    targets.insert(out)
                }
            }
        }
        return Array(targets).sorted(by: { $0.rawValue < $1.rawValue })
    }
}
