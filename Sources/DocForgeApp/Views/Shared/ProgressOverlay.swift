import SwiftUI
import DocForgeKit

public struct ProgressOverlay: View {
    public let status: ProcessingStatus

    public init(status: ProcessingStatus) {
        self.status = status
    }

    public var body: some View {
        if status.isProcessing {
            ZStack {
                Color.black.opacity(0.3)
                    .edgesIgnoringSafeArea(.all)

                VStack(spacing: 16) {
                    ProgressView(value: status.progress > 0 ? status.progress : nil)
                        .progressViewStyle(.circular)
                        .scaleEffect(1.2)

                    Text(status.message)
                        .font(.headline)
                        .foregroundColor(.primary)

                    if status.progress > 0 {
                        Text(status.progress.formattedPercent)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(28)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(nsColor: .windowBackgroundColor))
                        .shadow(color: Color.black.opacity(0.15), radius: 16, x: 0, y: 6)
                )
            }
            .transition(.opacity)
        }
    }
}

