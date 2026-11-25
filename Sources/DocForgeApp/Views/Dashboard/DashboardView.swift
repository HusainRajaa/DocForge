import SwiftUI
import DocForgeKit

public struct DashboardView: View {
    @EnvironmentObject var navState: AppNavigationState
    @StateObject private var viewModel = DashboardViewModel()

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                // Header
                headerSection

                // Search Bar
                searchSection

                // Drag & Drop Area
                DropZoneView(
                    droppedFiles: $viewModel.droppedFiles,
                    onToolSelected: { tool, files in
                        navState.droppedFilesForAction = files
                        navState.navigateTo(toolID: tool.id)
                    }
                )

                // If searching, display search results grid
                if !viewModel.searchQuery.isEmpty {
                    searchResultsSection
                } else {
                    // Favorites Section
                    if !viewModel.favoriteTools.isEmpty {
                        toolSection(
                            title: "Favorites",
                            icon: "star.fill",
                            color: .yellow,
                            tools: viewModel.favoriteTools
                        )
                    }

                    // Popular Quick Access
                    toolSection(
                        title: "Quick Access",
                        icon: "bolt.fill",
                        color: .orange,
                        tools: viewModel.popularTools
                    )

                    // Categorized Tool Sections
                    ForEach(ToolCategory.allCases) { category in
                        let catTools = viewModel.tools(in: category)
                        if !catTools.isEmpty {
                            toolSection(
                                title: category.rawValue,
                                icon: category.iconName,
                                color: .accentColor,
                                tools: catTools
                            )
                        }
                    }

                    // Recent History Section
                    recentHistorySection
                }
            }
            .padding(32)
        }
        .onAppear {
            viewModel.loadData()
        }
    }

    // MARK: - Sections

    private var headerSection: some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(LinearGradient(
                        colors: [Color.blue, Color.indigo],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .frame(width: 52, height: 52)
                    .shadow(color: Color.blue.opacity(0.3), radius: 8, x: 0, y: 4)

                Image(systemName: "doc.on.doc.fill")
                    .font(.system(size: 26))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text("DocForge")
                        .font(.system(size: 26, weight: .bold))

                    Text("v1.0")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.secondary.opacity(0.15)))
                }

                Text("All-in-One Native macOS Offline Document Toolkit")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button(action: {
                navState.navigateToSettings()
            }) {
                Label("Settings", systemImage: "gearshape")
            }
            .buttonStyle(.bordered)
        }
    }

    private var searchSection: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)

            TextField("Search PDF, Office, Image, OCR tools...", text: $viewModel.searchQuery)
                .textFieldStyle(.plain)
                .font(.body)

            if !viewModel.searchQuery.isEmpty {
                Button(action: { viewModel.searchQuery = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(nsColor: .controlBackgroundColor))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                )
        )
    }

    private var searchResultsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Search Results (\(viewModel.filteredTools.count))")
                .font(.title3)
                .fontWeight(.bold)

            if viewModel.filteredTools.isEmpty {
                Text("No tools match your search.")
                    .foregroundColor(.secondary)
                    .padding(.vertical, 20)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 16)], spacing: 16) {
                    ForEach(viewModel.filteredTools) { tool in
                        ToolCardView(
                            tool: tool,
                            isFavorite: viewModel.favoriteIDs.contains(tool.id),
                            onSelect: {
                                navState.navigateTo(toolID: tool.id)
                            },
                            onToggleFavorite: {
                                viewModel.toggleFavorite(toolID: tool.id)
                            }
                        )
                    }
                }
            }
        }
    }

    private func toolSection(
        title: String,
        icon: String,
        color: Color,
        tools: [ToolDefinition]
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .foregroundColor(color)
                Text(title)
                    .font(.title3)
                    .fontWeight(.bold)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 16)], spacing: 16) {
                ForEach(tools) { tool in
                    ToolCardView(
                        tool: tool,
                        isFavorite: viewModel.favoriteIDs.contains(tool.id),
                        onSelect: {
                            navState.navigateTo(toolID: tool.id)
                        },
                        onToggleFavorite: {
                            viewModel.toggleFavorite(toolID: tool.id)
                        }
                    )
                }
            }
        }
    }

    private var recentHistorySection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Recent Conversions", systemImage: "clock.arrow.circlepath")
                    .font(.title3)
                    .fontWeight(.bold)

                Spacer()

                if !viewModel.recentHistory.isEmpty {
                    Button("Clear History", action: viewModel.clearHistory)
                        .font(.caption)
                        .buttonStyle(.plain)
                        .foregroundColor(.secondary)
                }
            }

            if viewModel.recentHistory.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "clock")
                            .font(.system(size: 28))
                            .foregroundColor(.secondary.opacity(0.5))
                        Text("No recent document operations yet.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 24)
                    Spacer()
                }
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(nsColor: .controlBackgroundColor).opacity(0.5))
                )
            } else {
                VStack(spacing: 8) {
                    ForEach(viewModel.recentHistory.prefix(8)) { item in
                        HStack(spacing: 12) {
                            Image(systemName: "doc.fill")
                                .foregroundColor(.accentColor)
                                .font(.system(size: 18))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.outputFileName)
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                Text("\(item.toolName) • \(item.formattedSize) • \(item.formattedTime)")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            Button(action: {
                                FileManagerService.shared.openFile(url: item.outputFileURL)
                            }) {
                                Label("Open", systemImage: "arrow.up.forward.app")
                                    .font(.caption)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)

                            Button(action: {
                                FileManagerService.shared.revealInFinder(url: item.outputFileURL)
                            }) {
                                Image(systemName: "folder")
                                    .font(.caption)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            .help("Reveal in Finder")
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color(nsColor: .controlBackgroundColor))
                        )
                    }
                }
            }
        }
    }
}

