import SwiftUI
import DocForgeKit

public struct ImageConverterView: View {
    @EnvironmentObject var navState: AppNavigationState
    @StateObject private var viewModel = ImageViewModel()

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                HStack(spacing: 12) {
                    Image(systemName: "photo.stack")
                        .font(.title)
                        .foregroundColor(.purple)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Image Format Converter")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("Convert between JPG, PNG, HEIC, WEBP, and TIFF with resize & quality tuning.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }

                if viewModel.selectedImages.isEmpty {
                    FileDropTarget(onDrop: viewModel.addImages) {
                        VStack(spacing: 14) {
                            Image(systemName: "photo.badge.arrow.down")
                                .font(.system(size: 32))
                                .foregroundColor(.purple)
                            Text("Drop an image to convert")
                                .font(.headline)
                            FilePickerButton(
                                title: "Select Image...",
                                iconName: "photo",
                                allowedContentTypes: [.image],
                                allowsMultipleSelection: false,
                                onFilesSelected: viewModel.addImages
                            )
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 32)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color(nsColor: .controlBackgroundColor).opacity(0.6))
                        )
                    }
                } else if let file = viewModel.selectedImages.first {
                    // Current Image Card
                    HStack(spacing: 14) {
                        if let img = NSImage(contentsOf: file.url) {
                            Image(nsImage: img)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 60, height: 60)
                                .cornerRadius(8)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(file.name)
                                .font(.headline)
                            if let meta = viewModel.inspectedMetadata {
                                Text("\(file.formattedSize) • \(meta.dimensionsString) • \(meta.format)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        Spacer()
                        Button("Change Image") {
                            viewModel.selectedImages.removeAll()
                            viewModel.outputURL = nil
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))

                    // Configuration Options
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Conversion Settings")
                            .font(.headline)

                        HStack(spacing: 16) {
                            Text("Target Format:")
                                .font(.subheadline)
                                .foregroundColor(.secondary)

                            Picker("", selection: $viewModel.targetImageFormat) {
                                Text("PNG (.png)").tag(DocumentFormat.png)
                                Text("JPEG (.jpg)").tag(DocumentFormat.jpg)
                                Text("HEIC (.heic)").tag(DocumentFormat.heic)
                                Text("TIFF (.tiff)").tag(DocumentFormat.tiff)
                                Text("Bitmap (.bmp)").tag(DocumentFormat.bmp)
                            }
                            .frame(maxWidth: 200)
                        }

                        // Quality Slider
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Quality: \(Int(viewModel.imageQuality * 100))%")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Slider(value: $viewModel.imageQuality, in: 0.1...1.0, step: 0.05)
                        }

                        // Resize Inputs
                        HStack(spacing: 16) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Resize Width (px, optional)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                TextField("e.g. 1920", text: $viewModel.resizeWidthText)
                                    .textFieldStyle(.roundedBorder)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Resize Height (px, optional)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                TextField("e.g. 1080", text: $viewModel.resizeHeightText)
                                    .textFieldStyle(.roundedBorder)
                            }
                        }

                        // Rotation Angle
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Rotation: \(Int(viewModel.rotationAngle))°")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Picker("", selection: $viewModel.rotationAngle) {
                                Text("0° (Normal)").tag(0.0)
                                Text("90° Clockwise").tag(90.0)
                                Text("180° Inverted").tag(180.0)
                                Text("270° Counter-Clockwise").tag(270.0)
                            }
                            .pickerStyle(.segmented)
                        }

                        Button(action: viewModel.convertSingleImageFormat) {
                            Label("Convert Image Now", systemImage: "arrow.triangle.2.circlepath")
                                .frame(minWidth: 160)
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
                viewModel.addImages(navState.droppedFilesForAction)
                navState.droppedFilesForAction.removeAll()
            }
        }
    }
}

