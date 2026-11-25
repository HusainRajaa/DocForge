import SwiftUI
import DocForgeKit

@MainActor
public final class DashboardViewModel: ObservableObject {
    @Published public var searchQuery: String = ""
    @Published public var droppedFiles: [URL] = []
    @Published public var recentHistory: [HistoryItem] = []
    @Published public var favoriteIDs: Set<String> = []

    public init() {
        loadData()
    }

    public func loadData() {
        recentHistory = HistoryService.shared.getHistory()
        favoriteIDs = SettingsService.shared.favoriteToolIDs
    }

    public func toggleFavorite(toolID: String) {
        SettingsService.shared.toggleFavorite(toolID: toolID)
        favoriteIDs = SettingsService.shared.favoriteToolIDs
    }

    public var filteredTools: [ToolDefinition] {
        let all = ToolCatalog.allTools
        guard !searchQuery.trimmingCharacters(in: .whitespaces).isEmpty else {
            return all
        }

        let query = searchQuery.lowercased()
        return all.filter { tool in
            tool.title.lowercased().contains(query) ||
            tool.subtitle.lowercased().contains(query) ||
            tool.description.lowercased().contains(query) ||
            tool.keywords.contains(where: { $0.lowercased().contains(query) })
        }
    }

    public var favoriteTools: [ToolDefinition] {
        ToolCatalog.allTools.filter { favoriteIDs.contains($0.id) }
    }

    public var popularTools: [ToolDefinition] {
        ToolCatalog.allTools.filter { $0.isPopular }
    }

    public func tools(in category: ToolCategory) -> [ToolDefinition] {
        filteredTools.filter { $0.category == category }
    }

    public func clearHistory() {
        HistoryService.shared.clearHistory()
        recentHistory = []
    }
}

