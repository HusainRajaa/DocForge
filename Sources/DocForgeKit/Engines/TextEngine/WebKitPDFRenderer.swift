import Foundation
import WebKit
import AppKit

public final class WebKitPDFRenderer: NSObject, WKNavigationDelegate, @unchecked Sendable {
    public static let shared = WebKitPDFRenderer()

    private override init() {
        super.init()
    }

    /// Converts an HTML file or HTML string to PDF data using WebKit headless printing.
    @MainActor
    public func renderHTMLToPDF(htmlURL: URL, outputURL: URL) async throws {
        let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 612, height: 792))

        return try await withCheckedThrowingContinuation { continuation in
            var delegateHolder: NavigationDelegate?

            let delegate = NavigationDelegate { [weak webView] in
                guard let webView = webView else {
                    continuation.resume(throwing: DocForgeError.invalidDocument("WebView deallocated."))
                    return
                }

                let pdfConfig = WKPDFConfiguration()
                pdfConfig.rect = CGRect(x: 0, y: 0, width: 612, height: 792)

                webView.createPDF(configuration: pdfConfig) { result in
                    _ = delegateHolder // retain until completion
                    switch result {
                    case .success(let data):
                        do {
                            try data.write(to: outputURL)
                            continuation.resume()
                        } catch {
                            continuation.resume(throwing: DocForgeError.writeFailed(outputURL, underlying: error.localizedDescription))
                        }
                    case .failure(let error):
                        continuation.resume(throwing: DocForgeError.processExecutionFailed(exitCode: 1, details: error.localizedDescription))
                    }
                }
            } onFailure: { error in
                _ = delegateHolder
                continuation.resume(throwing: DocForgeError.processExecutionFailed(exitCode: 1, details: error.localizedDescription))
            }

            delegateHolder = delegate
            webView.navigationDelegate = delegate
            webView.loadFileURL(htmlURL, allowingReadAccessTo: htmlURL.deletingLastPathComponent())
        }
    }
}

private final class NavigationDelegate: NSObject, WKNavigationDelegate {
    private let onSuccess: () -> Void
    private let onFailure: (Error) -> Void

    init(onSuccess: @escaping () -> Void, onFailure: @escaping (Error) -> Void) {
        self.onSuccess = onSuccess
        self.onFailure = onFailure
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        // Slight delay to allow DOM/styles layout
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.onSuccess()
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        onFailure(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        onFailure(error)
    }
}

