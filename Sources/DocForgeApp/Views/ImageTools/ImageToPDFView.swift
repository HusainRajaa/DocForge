import SwiftUI
import DocForgeKit

public struct ImageToPDFView: View {
    @EnvironmentObject var navState: AppNavigationState
    @StateObject private var viewModel = ImageViewModel()

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                HStack(spacing: 12) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.title)
                        .foregroundColor(.purple)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Images to PDF")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("Convert PNG, JPG, HEIC, WEBP, or TIFF photos into a cleanly formatted PDF.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }

                // File Drop Target
                FileDropTarget(onDrop: viewModel.addImages) {
                    VStack(spacing: 14) {
                        Image(systemName: "photo.stack")
                            .font(.system(size: 32))
                            .foregroundColor(.purple)
                        Text("Drop Photos and Images Here")
                            .font(.headline)
                        Text("PNG, JPG, HEIC, WEBP, TIFF, BMP")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        FilePickerButton(
                            title: "Select Images...",
                            iconName: "photo.badge.plus",
                            allowedContentTypes: [.image],
                            allowsMultipleSelection: true,
                            onFilesSelected: viewModel.addImages
                        )
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 28)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color(nsColor: .controlBackgroundColor).opacity(0.6))
                    )
                }

                if !viewModel.selectedImages.isEmpty {
                    // Selected Images List
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Imported Images (\(viewModel.selectedImages.count))")
                                .font(.headline)
                            Spacer()
                            Button("Clear All") {
                                viewModel.selectedImages.removeAll()
                                viewModel.outputURL = nil
                            }
                            .font(.caption)
                            .buttonStyle(.plain)
                            .foregroundColor(.secondary)
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(viewModel.selectedImages.enumerated()), id: \.element.id) { index, imgFile in
                                    ZStack(alignment: .topTrailing) {
                                        VStack(spacing: 6) {
                                            if let img = NSImage(contentsOf: imgFile.url) {
                                                Image(nsImage: img)
                                                    .resizable()
                                                    .scaledToFill()
                                                    .frame(width: 90, height: 90)
                                                    .clipped()
                                                    .cornerRadius(8)
                                            } else {
                                                Rectangle()
                                                    .fill(Color.gray.opacity(0.2))
                                                    .frame(width: 90, height: 90)
                                                    .cornerRadius(8)
                                            }

                                            Text(imgFile.name)
                                                .font(.system(size: 10))
                                                .lineLimit(1)
                                                .frame(width: 90)
                                        }
                                        .padding(6)
                                        .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .controlBackgroundColor)))

                                        Button(action: { viewModel.removeImage(at: index) }) {
                                            Image(systemName: "xmark.circle.fill")
                                                .foregroundColor(.red)
                                                .font(.system(size: 14))
                                                .background(Circle().fill(Color.white))
                                        }
                                        .buttonStyle(.plain)
                                        .offset(x: 4, y: -4)
                                    }
                                }
                            }
                        }
                    }

                    // Layout & Page Configuration
                    VStack(alignment: .leading, spacing: 16) {
                        Text("PDF Page Layout Options")
                            .font(.headline)

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                            // Page Size
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Page Size")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Picker("", selection: $viewModel.pageSizePreset) {
                                    ForEach(PageSizePreset.allCases) { size in
                                        Text(size.rawValue).tag(size)
                                    }
                                }
                            }

                            // Orientation
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Orientation")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Picker("", selection: $viewModel.pageOrientation) {
                                    ForEach(PageOrientation.allCases) { ori in
                                        Text(ori.rawValue).tag(ori)
                                    }
                                }
                            }

                            // Margins
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Page Margins")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Picker("", selection: $viewModel.pageMargin) {
                                    ForEach(PageMargin.allCases) { margin in
                                        Text(margin.rawValue).tag(margin)
                                    }
                                }
                            }

                            // Image Fit
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Image Placement")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Picker("", selection: $viewModel.imageFitMode) {
                                    ForEach(ImageFitMode.allCases) { fit in
                                        Text(fit.rawValue).tag(fit)
                                    }
                                }
                            }
                        }

                        HStack(spacing: 16) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Output Filename")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                TextField("Images.pdf", text: $viewModel.customOutputName)
                                    .textFieldStyle(.roundedBorder)
                            }

                            Spacer()

                            Button(action: viewModel.convertImagesToPDF) {
                                Label("Build PDF Document", systemImage: "doc.richtext.fill")
                                    .frame(minWidth: 160)
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                        }
                        .padding(.top, 8)
                    }
                    .padding(20)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))

                    // Result Card
                    if let outputURL = viewModel.outputURL {
                        ResultActionCard(outputURL: outputURL) {
                            viewModel.outputURL = nil
                            viewModel.selectedImages.removeAll()
                        }
                    }
                }
            }
            .padding(32)
        }
        .overlay(ProgressOverlay(status: viewModel.status))
        .onAppear {
            if !navState.droppedFilesForAction.isEmpty {
                viewModel.addImages(navState.droppedFilesForAction)
                navState.droppedFilesForAction.removeAll()
            }
        }
    }
}

