import Foundation
import AppKit

extension URL {
    public var fileSizeFormatted: String {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: self.path),
              let size = attrs[.size] as? Int64 else {
            return "0 KB"
        }
        return ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }
}

extension Double {
    public var formattedPercent: String {
        return "\(Int(self * 100))%"
    }
}

