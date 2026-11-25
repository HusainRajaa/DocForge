import SwiftUI
import DocForgeKit

public struct DropZoneView: View {
    @Binding public var droppedFiles: [URL]
    public let onToolSelected: (ToolDefinition, [URL]) -> Void

    @State private var isTargeted = false

    public init(
        droppedFiles: Binding<[URL]>,
        onToolSelected: @escaping (ToolDefinition, [URL]) -> Void
    ) {
        self._droppedFiles = droppedFiles
        self.onToolSelected = onToolSelected
    }

    public var body: some View {
        VStack(spacing: 16) {
            if droppedFiles.isEmpty {
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.accentColor.opacity(0.1))
                            .frame(width: 56, height: 56)

                        Image(systemName: "arrow.down.doc.fill")
                            .font(.system(size: 26))
                            .foregroundColor(.accentColor)
                    }

                    VStack(spacing: 4) {
                        Text("Drop Documents or Images Here")
                            .font(.headline)
                        Text("Supports PDF, DOCX, PPTX, XLSX, PNG, JPG, HEIC, and more")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    FilePickerButton(
                        title: "Browse Files...",
                        iconName: "plus.circle",
                        allowsMultipleSelection: true
                    ) { urls in
                        droppedFiles = urls
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
            } else {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Label(
                            "\(droppedFiles.count) file\(droppedFiles.count > 1 ? "s" : "") imported",
                            systemImage: "doc.on.doc.fill"
                        )
                        .font(.headline)

                        Spacer()

                        Button(action: {
                            droppedFiles.removeAll()
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    }

                    // Display imported file badges
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(droppedFiles, id: \.self) { url in
                                HStack(spacing: 6) {
                                    Image(systemName: DocumentFormat.from(url: url)?.iconName ?? "doc.fill")
                                        .foregroundColor(.accentColor)
                                    Text(url.lastPathComponent)
                                        .font(.subheadline)
                                        .lineLimit(1)
                                    Text(url.fileSizeFormatted)
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color(nsColor: .controlBackgroundColor))
                                )
                            }
                        }
                    }

                    Divider()

                    Text("Recommended Actions for your files:")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    let tools = FileTypeHelper.recommendedTools(for: droppedFiles)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 180))], spacing: 10) {
                        ForEach(tools) { tool in
                            Button(action: {
                                onToolSelected(tool, droppedFiles)
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: tool.iconName)
                                        .foregroundColor(.accentColor)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(tool.title)
                                            .font(.caption)
                                            .fontWeight(.semibold)
                                            .foregroundColor(.primary)
                                        Text(tool.subtitle)
                                            .font(.system(size: 9))
                                            .foregroundColor(.secondary)
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 10))
                                        .foregroundColor(.secondary)
                                }
                                .padding(10)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color(nsColor: .controlBackgroundColor))
                                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.primary.opacity(0.08), lineWidth: 1))
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(20)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(nsColor: .controlBackgroundColor).opacity(0.6))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(
                            isTargeted ? Color.accentColor : Color.primary.opacity(0.12),
                            style: StrokeStyle(lineWidth: isTargeted ? 2.5 : 1.5, dash: [6, 4])
                        )
                )
        )
        .onDrop(of: [.fileURL], isTargeted: $isTargeted) { providers in
            var loadedURLs: [URL] = []
            let group = DispatchGroup()

            for provider in providers {
                group.enter()
                _ = provider.loadObject(ofClass: URL.self) { url, _ in
                    if let url = url {
                        loadedURLs.append(url)
                    }
                    group.leave()
                }
            }

            group.notify(queue: .main) {
                if !loadedURLs.isEmpty {
                    droppedFiles = loadedURLs
                }
            }
            return true
        }
    }
}

