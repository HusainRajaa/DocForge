import SwiftUI
import DocForgeKit

public struct PDFMergeView: View {
    @EnvironmentObject var navState: AppNavigationState
    @StateObject private var viewModel = PDFViewModel()

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                HStack(spacing: 12) {
                    Image(systemName: "plus.rectangle.on.rectangle")
                        .font(.title)
                        .foregroundColor(.red)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Merge PDF Files")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("Combine multiple PDF documents into a single file in any order.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }

                // File Selection & Drag Target
                FileDropTarget(onDrop: viewModel.addFiles) {
                    VStack(spacing: 14) {
                        Image(systemName: "arrow.down.doc")
                            .font(.system(size: 32))
                            .foregroundColor(.secondary)
                        Text("Drag and drop PDF files here")
                            .font(.headline)
                        Text("Or browse from your Mac")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        FilePickerButton(
                            title: "Add PDF Files...",
                            iconName: "plus.circle",
                            allowedContentTypes: [.pdf],
                            allowsMultipleSelection: true,
                            onFilesSelected: viewModel.addFiles
                        )
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 28)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color(nsColor: .controlBackgroundColor).opacity(0.6))
                    )
                }

                if !viewModel.selectedFiles.isEmpty {
                    // Selected Files List
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Files to Merge (\(viewModel.selectedFiles.count))")
                                .font(.headline)
                            Spacer()
                            let totalPages = viewModel.selectedFiles.compactMap { $0.pageCount }.reduce(0, +)
                            Text("Total Pages: \(totalPages)")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }

                        VStack(spacing: 8) {
                            ForEach(Array(viewModel.selectedFiles.enumerated()), id: \.element.id) { index, file in
                                HStack(spacing: 12) {
                                    Text("\(index + 1)")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .frame(width: 20)

                                    Image(systemName: "doc.richtext.fill")
                                        .foregroundColor(.red)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(file.name)
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                        Text("\(file.formattedSize) • \(file.pageCount ?? 0) pages")
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                    }

                                    Spacer()

                                    // Move Up
                                    if index > 0 {
                                        Button(action: { viewModel.moveFile(from: index, to: index - 1) }) {
                                            Image(systemName: "arrow.up")
                                                .font(.caption)
                                        }
                                        .buttonStyle(.plain)
                                    }

                                    // Move Down
                                    if index < viewModel.selectedFiles.count - 1 {
                                        Button(action: { viewModel.moveFile(from: index, to: index + 2) }) {
                                            Image(systemName: "arrow.down")
                                                .font(.caption)
                                        }
                                        .buttonStyle(.plain)
                                    }

                                    // Delete
                                    Button(action: { viewModel.removeFile(at: index) }) {
                                        Image(systemName: "trash")
                                            .font(.caption)
                                            .foregroundColor(.red)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color(nsColor: .controlBackgroundColor))
                                )
                            }
                        }

                        // Options & Output Name
                        HStack(spacing: 16) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Output Filename")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                TextField("Merged_Document.pdf", text: $viewModel.customMergedName)
                                    .textFieldStyle(.roundedBorder)
                            }

                            Spacer()

                            Button(action: viewModel.executeMerge) {
                                Label("Merge PDFs", systemImage: "plus.rectangle.on.rectangle")
                                    .frame(minWidth: 140)
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                            .disabled(viewModel.selectedFiles.count < 2)
                        }
                        .padding(.top, 12)
                    }
                }

                // Result Card
                if let outputURL = viewModel.outputURL {
                    ResultActionCard(outputURL: outputURL) {
                        viewModel.outputURL = nil
                        viewModel.selectedFiles.removeAll()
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
}

