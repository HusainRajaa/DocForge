import SwiftUI
import UniformTypeIdentifiers
import DocForgeKit

public struct OfficeConverterView: View {
    @EnvironmentObject var navState: AppNavigationState
    @StateObject private var viewModel = OfficeViewModel()

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                HStack(spacing: 12) {
                    Image(systemName: "briefcase.fill")
                        .font(.title)
                        .foregroundColor(.blue)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Office Document Converter")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("Locally convert Word (DOCX/DOC), PowerPoint (PPTX), and Excel (XLSX) to PDF & other formats.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }

                // LibreOffice Engine Status Badge
                HStack(spacing: 12) {
                    Image(systemName: viewModel.isLibreOfficeAvailable ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                        .foregroundColor(viewModel.isLibreOfficeAvailable ? .green : .orange)
                        .font(.system(size: 20))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(viewModel.isLibreOfficeAvailable ? "LibreOffice Engine Active" : "LibreOffice Not Detected")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        if let ver = viewModel.libreOfficeVersion {
                            Text(ver)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        } else {
                            Text("Install LibreOffice (`brew install --cask libreoffice`) for high-fidelity offline Office conversions.")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                    Spacer()
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(viewModel.isLibreOfficeAvailable ? Color.green.opacity(0.08) : Color.orange.opacity(0.08))
                )

                if viewModel.selectedFile == nil {
                    FileDropTarget(onDrop: { urls in
                        if let first = urls.first {
                            viewModel.setFile(first)
                        }
                    }) {
                        VStack(spacing: 14) {
                            Image(systemName: "arrow.down.doc")
                                .font(.system(size: 32))
                                .foregroundColor(.secondary)
                            Text("Drop Word, PowerPoint, or Excel Document Here")
                                .font(.headline)
                            Text("Supports DOCX, DOC, ODT, RTF, PPTX, PPT, ODP, XLSX, XLS, ODS, CSV")
                                .font(.caption)
                                .foregroundColor(.secondary)

                            FilePickerButton(
                                title: "Select Office File...",
                                iconName: "doc.fill",
                                allowedContentTypes: [.data],
                                allowsMultipleSelection: false
                            ) { urls in
                                if let first = urls.first {
                                    viewModel.setFile(first)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 36)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color(nsColor: .controlBackgroundColor).opacity(0.6))
                        )
                    }
                } else if let file = viewModel.selectedFile {
                    // Document Card
                    HStack(spacing: 14) {
                        Image(systemName: file.iconName)
                            .font(.title)
                            .foregroundColor(.blue)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(file.name)
                                .font(.headline)
                            Text("\(file.formattedSize) • \(file.format?.displayName ?? "Document")")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Button("Change File") {
                            viewModel.selectedFile = nil
                            viewModel.outputURL = nil
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))

                    // Format Selection & Action
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Conversion Settings")
                            .font(.headline)

                        HStack(spacing: 16) {
                            Text("Convert To:")
                                .font(.subheadline)
                                .foregroundColor(.secondary)

                            Picker("", selection: $viewModel.targetFormat) {
                                ForEach(viewModel.availableFormats) { fmt in
                                    Text(fmt.displayName).tag(fmt)
                                }
                            }
                            .frame(maxWidth: 240)
                        }

                        Button(action: viewModel.convert) {
                            Label("Convert Document Now", systemImage: "arrow.triangle.2.circlepath")
                                .frame(minWidth: 160)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(!viewModel.isLibreOfficeAvailable)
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
            if let dropped = navState.droppedFilesForAction.first {
                viewModel.setFile(dropped)
                navState.droppedFilesForAction.removeAll()
            }
        }
    }
}

