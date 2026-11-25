import SwiftUI
import DocForgeKit

public struct PDFMetadataView: View {
    @EnvironmentObject var navState: AppNavigationState
    @StateObject private var viewModel = PDFViewModel()

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                HStack(spacing: 12) {
                    Image(systemName: "info.circle")
                        .font(.title)
                        .foregroundColor(.red)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("PDF Metadata Editor")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("Inspect and update Title, Author, Subject, and Keywords.")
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
                            Text("Drop a PDF file here")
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
                    // Document Card
                    HStack(spacing: 14) {
                        Image(systemName: "doc.richtext.fill")
                            .font(.title)
                            .foregroundColor(.red)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(file.name)
                                .font(.headline)
                            Text("\(file.formattedSize) • \(file.pageCount ?? 0) pages")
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
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))

                    // Form Fields
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Edit Properties")
                            .font(.headline)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Title")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            TextField("Document Title", text: $viewModel.metaTitle)
                                .textFieldStyle(.roundedBorder)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Author")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            TextField("Author Name", text: $viewModel.metaAuthor)
                                .textFieldStyle(.roundedBorder)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Subject")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            TextField("Subject or Topic", text: $viewModel.metaSubject)
                                .textFieldStyle(.roundedBorder)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Keywords (comma separated)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            TextField("invoice, tax, 2026", text: $viewModel.metaKeywords)
                                .textFieldStyle(.roundedBorder)
                        }

                        Button(action: viewModel.executeSaveMetadata) {
                            Label("Save Metadata", systemImage: "checkmark.circle.fill")
                                .frame(minWidth: 140)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .padding(.top, 8)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))

                    // Result Card
                    if let outputURL = viewModel.outputURL {
                        ResultActionCard(outputURL: outputURL) {
                            viewModel.outputURL = nil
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
}

