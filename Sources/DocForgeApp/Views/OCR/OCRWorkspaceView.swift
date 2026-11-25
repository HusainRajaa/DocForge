import SwiftUI
import DocForgeKit

public struct OCRWorkspaceView: View {
    @EnvironmentObject var navState: AppNavigationState
    @StateObject private var viewModel = OCRViewModel()

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 12) {
                Image(systemName: "text.viewfinder")
                    .font(.title)
                    .foregroundColor(.teal)
                VStack(alignment: .leading, spacing: 2) {
                    Text("OCR & Text Extractor")
                        .font(.title2)
                        .fontWeight(.bold)
                    Text("Offline Apple Vision framework OCR. Inspect, edit, copy, and export recognized text.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                Spacer()

                if viewModel.loadedURL != nil {
                    Button(action: {
                        viewModel.loadedURL = nil
                        viewModel.previewImage = nil
                        viewModel.recognizedText = ""
                        viewModel.outputURL = nil
                    }) {
                        Label("Change Document", systemImage: "arrow.uturn.backward")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .background(Color(nsColor: .controlBackgroundColor))

            Divider()

            if viewModel.loadedURL == nil {
                // Empty state drop zone
                VStack(spacing: 20) {
                    Spacer()
                    Image(systemName: "text.viewfinder")
                        .font(.system(size: 64))
                        .foregroundColor(.teal.opacity(0.4))

                    VStack(spacing: 6) {
                        Text("Drop Image or Scanned PDF Here")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("Apple Vision AI runs 100% locally on device with no cloud uploads.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }

                    FilePickerButton(
                        title: "Select Document or Image...",
                        iconName: "doc.viewfinder",
                        allowedContentTypes: [.image, .pdf],
                        allowsMultipleSelection: false
                    ) { urls in
                        if let first = urls.first {
                            viewModel.loadFile(first)
                        }
                    }
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    FileDropTarget(onDrop: { urls in
                        if let first = urls.first {
                            viewModel.loadFile(first)
                        }
                    }) {
                        Color.clear
                    }
                )
            } else {
                // Main Workspace: Split View (Preview on Left, Editable Text on Right)
                HSplitView {
                    // Left Column: Document Preview
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Document Preview")
                                .font(.headline)
                            Spacer()
                            if let url = viewModel.loadedURL {
                                Text(url.lastPathComponent)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                        }

                        if let img = viewModel.previewImage {
                            ScrollView {
                                Image(nsImage: img)
                                    .resizable()
                                    .scaledToFit()
                                    .cornerRadius(8)
                                    .shadow(radius: 4)
                                    .padding(8)
                            }
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .controlBackgroundColor).opacity(0.5)))
                        } else {
                            ProgressView("Rendering document...")
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                    .padding(20)
                    .frame(minWidth: 320, maxWidth: .infinity)

                    // Right Column: Editable Recognized Text
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Recognized Text (Editable)")
                                .font(.headline)

                            Spacer()

                            if viewModel.averageConfidence > 0 {
                                Text("\(Int(viewModel.averageConfidence * 100))% Confidence")
                                    .font(.caption2)
                                    .fontWeight(.semibold)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(Color.green.opacity(0.15)))
                                    .foregroundColor(.green)
                            }

                            Button(action: viewModel.copyToClipboard) {
                                Label(viewModel.isCopied ? "Copied!" : "Copy Text", systemImage: viewModel.isCopied ? "checkmark" : "doc.on.doc")
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }

                        TextEditor(text: $viewModel.recognizedText)
                            .font(.system(.body, design: .monospaced))
                            .padding(8)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color(nsColor: .textBackgroundColor)))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.primary.opacity(0.1), lineWidth: 1))

                        // Stats & Export Actions
                        HStack(spacing: 12) {
                            Text("\(viewModel.recognizedText.count) characters • \(viewModel.recognizedLinesCount) lines")
                                .font(.caption)
                                .foregroundColor(.secondary)

                            Spacer()

                            Button(action: viewModel.exportAsText) {
                                Label("Save as .TXT", systemImage: "arrow.down.doc")
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.regular)

                            Button(action: viewModel.exportAsSearchablePDF) {
                                Label("Export Searchable PDF", systemImage: "doc.richtext.fill")
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.regular)
                        }

                        if let outputURL = viewModel.outputURL {
                            ResultActionCard(outputURL: outputURL) {
                                viewModel.outputURL = nil
                            }
                            .padding(.top, 8)
                        }
                    }
                    .padding(20)
                    .frame(minWidth: 380, maxWidth: .infinity)
                }
            }
        }
        .overlay(ProgressOverlay(status: viewModel.status))
        .onAppear {
            if let dropped = navState.droppedFilesForAction.first {
                viewModel.loadFile(dropped)
                navState.droppedFilesForAction.removeAll()
            }
        }
    }
}

