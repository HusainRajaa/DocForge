import Foundation
import AppKit

/// Represents a loaded or selected document file in the DocForge workspace.
public struct DocumentFile: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let url: URL
    public let name: String
    public let format: DocumentFormat?
    public let fileSize: Int64
    public var pageCount: Int?

    public init(url: URL, id: UUID = UUID(), pageCount: Int? = nil) {
        self.id = id
        self.url = url
        self.name = url.lastPathComponent
        self.format = DocumentFormat.from(url: url)
        self.pageCount = pageCount

        if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
           let size = attrs[.size] as? Int64 {
            self.fileSize = size
        } else {
            self.fileSize = 0
        }
    }

    public var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: fileSize, countStyle: .file)
    }

    public var iconName: String {
        format?.iconName ?? "doc.fill"
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
        hasher.combine(url)
    }

    public static func == (lhs: DocumentFile, rhs: DocumentFile) -> Bool {
        lhs.id == rhs.id && lhs.url == rhs.url
    }
}

