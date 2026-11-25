import SwiftUI
import DocForgeKit

public struct PDFCompressView: View {
    @EnvironmentObject var navState: AppNavigationState
    @StateObject private var viewModel = PDFViewModel()

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                HStack(spacing: 12) {
                    Image(systemName: "arrow.down.right.and.arrow.up.left")
                        .font(.title)
                        .foregroundColor(.red)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Compress PDF")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("Significantly reduce PDF file size while maintaining readability.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }

                if viewModel.selectedFiles.isEmpty {
                    FileDropTarget(onDrop: viewModel.addFiles) {
                        VStack(spacing: 14) {
                            Image(systemName: "arrow.down.doc")
                                .font(.system(size: 32))
                                .foregroundColor(.secondary)
                            Text("Drop a PDF file to Compress")
                                .font(.headline)
                            FilePickerButton(
                                title: "Select PDF...",
                                iconName: "doc.fill",
                                allowedContentTypes: [.pdf],
                                allowsMultipleSelection: false,
                                onFilesSelected: viewModel.addFiles
                            )
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 32)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color(nsColor: .controlBackgroundColor).opacity(0.6))
                        )
                    }
                } else if let file = viewModel.selectedFiles.first {
                    // Current File Card
                    HStack(spacing: 14) {
                        Image(systemName: "doc.richtext.fill")
                            .font(.title)
                            .foregroundColor(.red)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(file.name)
                                .font(.headline)
                            Text("Original size: \(file.formattedSize) • \(file.pageCount ?? 0) pages")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Button("Change File") {
                            viewModel.selectedFiles.removeAll()
                            viewModel.outputURL = nil
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(nsColor: .controlBackgroundColor))
                    )

                    // Compression Level Selector Cards
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Compression Level")
                            .font(.headline)

                        HStack(spacing: 14) {
                            compressionCard(
                                level: .low,
                                title: "Low Compression",
                                subtitle: "Best image quality, minor size reduction",
                                icon: "photo.badge.checkmark"
                            )
                            compressionCard(
                                level: .medium,
                                title: "Balanced (Recommended)",
                                subtitle: "Great balance between size & clarity",
                                icon: "scalemass.fill"
                            )
                            compressionCard(
                                level: .high,
                                title: "High Compression",
                                subtitle: "Smallest possible file size",
                                icon: "bolt.fill"
                            )
                        }

                        Button(action: viewModel.executeCompress) {
                            Label("Compress PDF Now", systemImage: "arrow.down.right.and.arrow.up.left")
                                .frame(minWidth: 160)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .padding(.top, 8)
                    }
                    .padding(20)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(nsColor: .controlBackgroundColor))
                    )

                    // Result Comparison Card
                    if let outputURL = viewModel.outputURL {
                        VStack(spacing: 16) {
                            ResultActionCard(outputURL: outputURL) {
                                viewModel.outputURL = nil
                            }

                            if viewModel.compressedFileSize > 0 && viewModel.originalFileSize > 0 {
                                let orig = viewModel.originalFileSize
                                let comp = viewModel.compressedFileSize
                                let savings = Double(max(0, orig - comp)) / Double(orig) * 100.0

                                HStack(spacing: 20) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Original:")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                        Text(ByteCountFormatter.string(fromByteCount: orig, countStyle: .file))
                                            .font(.headline)
                                    }
                                    Image(systemName: "arrow.right")
                                        .foregroundColor(.secondary)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Compressed:")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                        Text(ByteCountFormatter.string(fromByteCount: comp, countStyle: .file))
                                            .font(.headline)
                                            .foregroundColor(.green)
                                    }
                                    Spacer()
                                    Text("\(Int(savings))% Smaller")
                                        .font(.title3)
                                        .fontWeight(.bold)
                                        .foregroundColor(.green)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(Color.green.opacity(0.12)))
                                }
                                .padding(16)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))
                            }
                        }
                    }
                }
            }
            .padding(32)
        }
        .overlay(ProgressOverlay(status: viewModel.status))
        .onAppear {
            if !navState.droppedFilesForAction.isEmpty {
                viewModel.addFiles(navState.droppedFilesForAction)
                navState.droppedFilesForAction.removeAll()
            }
        }
    }

    private func compressionCard(
        level: PDFCompressionLevel,
        title: String,
        subtitle: String,
        icon: String
    ) -> some View {
        let isSelected = viewModel.compressionLevel == level
        return Button(action: {
            viewModel.compressionLevel = level
        }) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 18))
                        .foregroundColor(isSelected ? .accentColor : .secondary)
                    Spacer()
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.accentColor)
                    }
                }

                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)

                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(isSelected ? Color.accentColor : Color.primary.opacity(0.08), lineWidth: isSelected ? 2 : 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

