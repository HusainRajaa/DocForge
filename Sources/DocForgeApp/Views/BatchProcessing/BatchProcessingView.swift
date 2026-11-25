import SwiftUI
import DocForgeKit

public struct BatchProcessingView: View {
    @EnvironmentObject var navState: AppNavigationState
    @StateObject private var viewModel = BatchViewModel()

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 12) {
                Image(systemName: "square.stack.3d.up.fill")
                    .font(.title)
                    .foregroundColor(.orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Batch Document Processing")
                        .font(.title2)
                        .fontWeight(.bold)
                    Text("Queue multiple documents and execute conversions, compression, or OCR concurrently.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                Spacer()

                if !viewModel.items.isEmpty {
                    Button("Clear All", action: viewModel.clearAll)
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .disabled(viewModel.isRunning)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .background(Color(nsColor: .controlBackgroundColor))

            Divider()

            // Configuration Bar
            HStack(spacing: 16) {
                // Operation selector
                HStack(spacing: 8) {
                    Text("Action:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Picker("", selection: $viewModel.selectedOperation) {
                        Text("Convert to PDF").tag("to_pdf")
                        Text("Compress PDFs").tag("compress_pdf")
                        Text("Extract Text").tag("extract_text")
                        Text("OCR Text Extractor").tag("ocr_text")
                        Text("Combine Images to One PDF").tag("combine_images")
                    }
                    .frame(maxWidth: 240)
                    .disabled(viewModel.isRunning)
                }

                Spacer()

                // Add Files Button
                FilePickerButton(
                    title: "Add Files...",
                    iconName: "plus",
                    allowsMultipleSelection: true,
                    onFilesSelected: viewModel.addFiles
                )
                .controlSize(.small)
                .disabled(viewModel.isRunning)

                // Start / Cancel Button
                if viewModel.isRunning {
                    Button(action: viewModel.cancel) {
                        Label("Cancel Batch", systemImage: "xmark.circle")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                } else {
                    Button(action: viewModel.startBatch) {
                        Label("Start Batch (\(viewModel.items.count))", systemImage: "play.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .disabled(viewModel.items.isEmpty)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(Color(nsColor: .controlBackgroundColor).opacity(0.4))

            Divider()

            if viewModel.isRunning {
                // Progress Bar
                ProgressView(value: viewModel.overallProgress)
                    .padding(.horizontal, 24)
                    .padding(.top, 10)
            }

            if viewModel.items.isEmpty {
                // Empty state
                VStack(spacing: 16) {
                    Spacer()
                    Image(systemName: "square.stack.3d.up")
                        .font(.system(size: 64))
                        .foregroundColor(.orange.opacity(0.4))

                    VStack(spacing: 4) {
                        Text("Batch Processing Queue is Empty")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("Drop a batch of documents or images here to get started.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }

                    FilePickerButton(
                        title: "Add Files to Queue...",
                        iconName: "plus.circle",
                        allowsMultipleSelection: true,
                        onFilesSelected: viewModel.addFiles
                    )
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    FileDropTarget(onDrop: viewModel.addFiles) {
                        Color.clear
                    }
                )
            } else {
                // Batch Queue Table
                List {
                    ForEach(Array(viewModel.items.enumerated()), id: \.element.id) { index, item in
                        HStack(spacing: 14) {
                            Text("\(index + 1)")
                                .font(.caption)
                                .fontWeight(.bold)
                                .frame(width: 24)
                                .foregroundColor(.secondary)

                            Image(systemName: item.inputFile.iconName)
                                .foregroundColor(.accentColor)
                                .font(.system(size: 18))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.inputFile.name)
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                Text("\(item.inputFile.formattedSize) • \(item.inputFile.format?.displayName ?? "File")")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            // Status Badge
                            statusBadge(for: item)

                            // Actions
                            if let outURL = item.outputURL {
                                Button("Open") {
                                    FileManagerService.shared.openFile(url: outURL)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)

                                Button("Reveal") {
                                    FileManagerService.shared.revealInFinder(url: outURL)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            } else if !viewModel.isRunning {
                                Button(action: { viewModel.removeItem(at: index) }) {
                                    Image(systemName: "trash")
                                        .foregroundColor(.red)
                                        .font(.caption)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .onAppear {
            if !navState.droppedFilesForAction.isEmpty {
                viewModel.addFiles(navState.droppedFilesForAction)
                navState.droppedFilesForAction.removeAll()
            }
        }
    }

    private func statusBadge(for item: BatchItem) -> some View {
        HStack(spacing: 6) {
            switch item.status {
            case .idle:
                Text("Ready")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            case .queued:
                Text("Queued")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            case .processing(let progress, _):
                ProgressView()
                    .scaleEffect(0.6)
                Text(progress > 0 ? progress.formattedPercent : "Processing...")
                    .font(.caption2)
                    .foregroundColor(.accentColor)
            case .completed:
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                    .font(.caption)
                Text("Done")
                    .font(.caption2)
                    .foregroundColor(.green)
            case .failed(let err):
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundColor(.red)
                    .font(.caption)
                Text("Error")
                    .font(.caption2)
                    .foregroundColor(.red)
                    .help(err)
            case .cancelled:
                Text("Cancelled")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(Capsule().fill(Color.secondary.opacity(0.1)))
    }
}

