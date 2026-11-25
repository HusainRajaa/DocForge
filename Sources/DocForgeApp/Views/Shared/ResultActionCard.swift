import SwiftUI
import AppKit
import DocForgeKit

public struct ResultActionCard: View {
    public let outputURL: URL
    public let onReset: () -> Void

    public init(outputURL: URL, onReset: @escaping () -> Void) {
        self.outputURL = outputURL
        self.onReset = onReset
    }

    public var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 16) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 36))
                    .foregroundColor(.green)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Operation Completed Successfully!")
                        .font(.headline)
                    Text("\(outputURL.lastPathComponent) • \(outputURL.fileSizeFormatted)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button("Done", action: onReset)
                    .buttonStyle(.bordered)
            }
            .padding(.horizontal, 4)

            Divider()

            HStack(spacing: 12) {
                Button(action: {
                    FileManagerService.shared.openFile(url: outputURL)
                }) {
                    Label("Open File", systemImage: "arrow.up.forward.app")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Button(action: {
                    FileManagerService.shared.revealInFinder(url: outputURL)
                }) {
                    Label("Reveal in Finder", systemImage: "folder")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(nsColor: .controlBackgroundColor))
                .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 3)
        )
    }
}

