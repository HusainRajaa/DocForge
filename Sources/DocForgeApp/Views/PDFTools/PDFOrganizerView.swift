import SwiftUI
import DocForgeKit

public struct PDFOrganizerView: View {
    @EnvironmentObject var navState: AppNavigationState
    @StateObject private var viewModel = PageOrganizerViewModel()

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            // Top Toolbar
            toolbarView
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
                .background(Color(nsColor: .controlBackgroundColor))
            Divider()

            if viewModel.loadedPDFURL == nil {
                emptyStateView
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        if let outputURL = viewModel.outputURL {
                            ResultActionCard(outputURL: outputURL) {
                                viewModel.outputURL = nil
                                viewModel.status = .idle
                            }
                            .padding(.horizontal, 24)
                            .padding(.top, 16)
                        }

                        // Grid of Page Thumbnails
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 160, maximum: 200), spacing: 20)], spacing: 24) {
                            ForEach(Array(viewModel.pages.enumerated()), id: \.element.id) { index, card in
                                pageCardView(index: index, card: card)
                            }
                        }
                        .padding(24)
                    }
                }
            }
        }
        .onAppear {
            if let dropped = navState.droppedFilesForAction.first, dropped.pathExtension.lowercased() == "pdf" {
                viewModel.loadDocument(url: dropped)
                navState.droppedFilesForAction.removeAll()
            }
        }
        .sheet(item: Binding<PreviewItem?>(
            get: {
                if let idx = viewModel.previewPageIndex, let img = viewModel.previewImage {
                    return PreviewItem(pageNumber: idx, image: img)
                }
                return nil
            },
            set: { _ in
                viewModel.previewPageIndex = nil
                viewModel.previewImage = nil
            }
        )) { item in
            VStack(spacing: 16) {
                HStack {
                    Text("Page \(item.pageNumber) Preview")
                        .font(.headline)
                    Spacer()
                    Button("Close") {
                        viewModel.previewPageIndex = nil
                        viewModel.previewImage = nil
                    }
                    .buttonStyle(.bordered)
                }

                Image(nsImage: item.image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 700, maxHeight: 750)
                    .shadow(radius: 6)
            }
            .padding(24)
            .frame(minWidth: 500, minHeight: 600)
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "square.grid.2x2")
                .font(.system(size: 64))
                .foregroundColor(.secondary.opacity(0.4))

            VStack(spacing: 6) {
                Text("Visual PDF Page Organizer")
                    .font(.title2)
                    .fontWeight(.bold)
                Text("Select a PDF to view thumbnails, reorder, rotate, delete, or duplicate pages.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            FilePickerButton(
                title: "Select PDF Document...",
                iconName: "doc.fill",
                allowedContentTypes: [.pdf],
                allowsMultipleSelection: false
            ) { urls in
                if let first = urls.first {
                    viewModel.loadDocument(url: first)
                }
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var toolbarView: some View {
        HStack(spacing: 12) {
            if let fileURL = viewModel.loadedPDFURL {
                HStack(spacing: 6) {
                    Image(systemName: "doc.richtext.fill")
                        .foregroundColor(.red)
                    Text(fileURL.lastPathComponent)
                        .font(.headline)
                        .lineLimit(1)
                    Text("(\(viewModel.pages.count) pages)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                // Selection Actions
                Button("Select All", action: viewModel.selectAll)
                    .controlSize(.small)
                Button("Deselect", action: viewModel.deselectAll)
                    .controlSize(.small)

                Divider().frame(height: 18)

                // Bulk Edit Actions
                Button(action: { viewModel.rotateSelected(clockwise: true) }) {
                    Label("Rotate", systemImage: "rotate.right")
                }
                .controlSize(.small)
                .help("Rotate selected pages 90° clockwise")

                Button(action: viewModel.duplicateSelected) {
                    Label("Duplicate", systemImage: "plus.square.on.square")
                }
                .controlSize(.small)

                Button(action: viewModel.deleteSelected) {
                    Label("Delete", systemImage: "trash")
                        .foregroundColor(.red)
                }
                .controlSize(.small)

                Divider().frame(height: 18)

                // Page Additions
                Menu {
                    Button("Insert Blank Page at Beginning") { viewModel.insertBlankPage(at: 0) }
                    Button("Insert Blank Page at End") { viewModel.insertBlankPage(at: viewModel.pages.count) }
                    Button("Remove Blank Pages", action: viewModel.removeBlankPages)
                } label: {
                    Label("Pages", systemImage: "plus.circle")
                }
                .controlSize(.small)

                Button(action: { viewModel.extractSelected() }) {
                    Label("Extract Selected", systemImage: "arrow.up.right.square")
                }
                .controlSize(.small)

                Button(action: { viewModel.exportDocument() }) {
                    Label("Save Changes", systemImage: "square.and.arrow.down.fill")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            } else {
                Text("No PDF loaded")
                    .foregroundColor(.secondary)
                Spacer()
            }
        }
    }

    private func pageCardView(index: Int, card: PageCardModel) -> some View {
        VStack(spacing: 8) {
            // Thumbnail container
            ZStack(alignment: .topTrailing) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.white)
                        .shadow(color: Color.black.opacity(card.isSelected ? 0.25 : 0.08), radius: card.isSelected ? 8 : 4, x: 0, y: 2)

                    if let thumb = card.thumbnail {
                        Image(nsImage: thumb)
                            .resizable()
                            .scaledToFit()
                            .padding(8)
                    } else {
                        ProgressView()
                            .scaleEffect(0.8)
                    }
                }
                .frame(height: 190)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(card.isSelected ? Color.accentColor : Color.primary.opacity(0.1), lineWidth: card.isSelected ? 2.5 : 1)
                )

                // Selection checkmark
                Button(action: {
                    viewModel.pages[index].isSelected.toggle()
                }) {
                    Image(systemName: card.isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 20))
                        .foregroundColor(card.isSelected ? .accentColor : .gray.opacity(0.6))
                        .background(Circle().fill(Color.white))
                        .padding(8)
                }
                .buttonStyle(.plain)
            }
            .onTapGesture {
                viewModel.pages[index].isSelected.toggle()
            }

            // Bottom card info & quick controls
            HStack(spacing: 6) {
                Text("Page \(index + 1)")
                    .font(.caption)
                    .fontWeight(.semibold)

                Spacer()

                // Move Left / Up
                if index > 0 {
                    Button(action: { viewModel.movePage(from: index, to: index - 1) }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 11))
                    }
                    .buttonStyle(.plain)
                    .help("Move Page Earlier")
                }

                // Move Right / Down
                if index < viewModel.pages.count - 1 {
                    Button(action: { viewModel.movePage(from: index, to: index + 2) }) {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11))
                    }
                    .buttonStyle(.plain)
                    .help("Move Page Later")
                }

                // Rotate
                Button(action: { viewModel.rotatePage(at: index, clockwise: true) }) {
                    Image(systemName: "rotate.right")
                        .font(.system(size: 11))
                }
                .buttonStyle(.plain)
                .help("Rotate 90° Clockwise")

                // Preview
                Button(action: { viewModel.showPreview(for: index) }) {
                    Image(systemName: "eye")
                        .font(.system(size: 11))
                }
                .buttonStyle(.plain)
                .help("Preview Full Page")

                // Delete
                Button(action: { viewModel.deletePage(at: index) }) {
                    Image(systemName: "trash")
                        .font(.system(size: 11))
                        .foregroundColor(.red)
                }
                .buttonStyle(.plain)
                .help("Delete Page")
            }
            .padding(.horizontal, 4)
        }
    }
}

private struct PreviewItem: Identifiable {
    let id = UUID()
    let pageNumber: Int
    let image: NSImage
}

