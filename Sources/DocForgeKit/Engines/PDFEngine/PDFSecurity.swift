import Foundation
import PDFKit

public final class PDFSecurity: Sendable {
    public static let shared = PDFSecurity()

    public init() {}

    /// Encrypts a PDF document with user and/or owner password and writes to destination URL.
    public func protect(
        document: PDFDocument,
        userPassword: String,
        ownerPassword: String? = nil,
        outputURL: URL
    ) throws {
        let owner = ownerPassword ?? userPassword
        let options: [PDFDocumentWriteOption: Any] = [
            .userPasswordOption: userPassword,
            .ownerPasswordOption: owner
        ]

        guard document.write(to: outputURL, withOptions: options) else {
            throw DocForgeError.writeFailed(outputURL, underlying: "Failed to encrypt and save PDF document.")
        }
    }

    /// Removes password protection from a password-locked PDF given the correct password.
    public func unlock(
        inputURL: URL,
        password: String,
        outputURL: URL
    ) throws {
        guard let doc = PDFDocument(url: inputURL) else {
            throw DocForgeError.invalidDocument("Could not read document at \(inputURL.lastPathComponent)")
        }

        if doc.isLocked {
            let unlocked = doc.unlock(withPassword: password)
            guard unlocked else {
                throw DocForgeError.invalidPassword
            }
        }

        // Save unencrypted by transferring pages to a clean unencrypted document
        let unencryptedDoc = PDFDocument()
        for i in 0..<doc.pageCount {
            if let page = doc.page(at: i) {
                unencryptedDoc.insert(page, at: unencryptedDoc.pageCount)
            }
        }

        guard unencryptedDoc.write(to: outputURL) else {
            throw DocForgeError.writeFailed(outputURL, underlying: "Failed to write unencrypted document.")
        }
    }

    /// Checks if a PDF is password protected.
    public func isProtected(url: URL) -> Bool {
        guard let doc = PDFDocument(url: url) else { return false }
        return doc.isLocked || doc.isEncrypted
    }
}
