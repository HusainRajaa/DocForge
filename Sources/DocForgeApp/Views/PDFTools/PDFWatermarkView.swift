import SwiftUI
import DocForgeKit

public struct PDFWatermarkView: View {
    @EnvironmentObject var navState: AppNavigationState
    @StateObject private var viewModel = PDFViewModel()

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                HStack(spacing: 12) {
                    Image(systemName: "shield.lefthalf.filled")
                        .font(.title)
                        .foregroundColor(.red)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Watermark & Page Numbers")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("Add custom text stamps, security watermarks, and page numbers.")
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

                    // Options Grid
                    HStack(alignment: .top, spacing: 20) {
                        // Watermark Settings
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Watermark Settings")
                                .font(.headline)

                            VStack(alignment: .leading, spacing: 4) {
                                Text("Watermark Text")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                TextField("CONFIDENTIAL", text: $viewModel.watermarkText)
                                    .textFieldStyle(.roundedBorder)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text("Font Size: \(Int(viewModel.watermarkFontSize)) pt")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Slider(value: $viewModel.watermarkFontSize, in: 20...100, step: 2)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text("Rotation Angle: \(Int(viewModel.watermarkRotation))°")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Slider(value: $viewModel.watermarkRotation, in: 0...90, step: 5)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text("Opacity: \(Int(viewModel.watermarkOpacity * 100))%")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Slider(value: $viewModel.watermarkOpacity, in: 0.05...0.8, step: 0.05)
                            }
                        }
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))

                        // Page Numbers Settings
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Page Numbering")
                                .font(.headline)

                            Toggle("Add Page Numbers", isOn: $viewModel.addPageNumbers)
                                .toggleStyle(.switch)

                            if viewModel.addPageNumbers {
                                Picker("Position", selection: $viewModel.pageNumberPosition) {
                                    ForEach(PDFPageNumberOptions.Position.allCases, id: \.self) { pos in
                                        Text(pos.rawValue).tag(pos)
                                    }
                                }
                            }
                            Spacer()
                        }
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))
                    }

                    Button(action: viewModel.executeWatermark) {
                        Label("Apply Watermark & Save", systemImage: "shield.lefthalf.filled")
                            .frame(minWidth: 160)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)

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

