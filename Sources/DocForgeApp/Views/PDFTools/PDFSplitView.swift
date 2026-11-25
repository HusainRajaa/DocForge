import SwiftUI
import DocForgeKit

public struct PDFSplitView: View {
    @EnvironmentObject var navState: AppNavigationState
    @StateObject private var viewModel = PDFViewModel()

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                HStack(spacing: 12) {
                    Image(systemName: "scissors")
                        .font(.title)
                        .foregroundColor(.red)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Split PDF")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("Separate a PDF into single pages, chapter ranges, or fixed chunks.")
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
                            Text("Drop a PDF file to Split")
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
                    // Document Info Card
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
                            viewModel.generatedSplitFiles.removeAll()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(nsColor: .controlBackgroundColor))
                    )

                    // Split Mode Options
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Split Settings")
                            .font(.headline)

                        Picker("Split Mode", selection: $viewModel.splitModeString) {
                            Text("Extract All Pages (1 file per page)").tag("all")
                            Text("Custom Page Ranges").tag("ranges")
                            Text("Every N Pages").tag("everyN")
                        }
                        .pickerStyle(.radioGroup)

                        if viewModel.splitModeString == "ranges" {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Enter ranges (e.g. 1-3, 5, 8-10):")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                TextField("1-3, 5", text: $viewModel.splitRangeText)
                                    .textFieldStyle(.roundedBorder)
                            }
                        } else if viewModel.splitModeString == "everyN" {
                            Stepper("Chunk Size: Every \(viewModel.splitChunkSize) pages", value: $viewModel.splitChunkSize, in: 1...100)
                        }

                        Button(action: viewModel.executeSplit) {
                            Label("Split PDF Now", systemImage: "scissors")
                                .frame(minWidth: 140)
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

                    // Generated Split Files List
                    if !viewModel.generatedSplitFiles.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Generated Files (\(viewModel.generatedSplitFiles.count))")
                                .font(.headline)

                            ForEach(viewModel.generatedSplitFiles, id: \.self) { url in
                                HStack {
                                    Image(systemName: "doc.fill")
                                        .foregroundColor(.red)
                                    Text(url.lastPathComponent)
                                        .font(.subheadline)
                                    Spacer()
                                    Button("Open") {
                                        FileManagerService.shared.openFile(url: url)
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)

                                    Button("Reveal") {
                                        FileManagerService.shared.revealInFinder(url: url)
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                }
                                .padding(10)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Color(nsColor: .controlBackgroundColor)))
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
}

