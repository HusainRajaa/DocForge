import SwiftUI
import DocForgeKit

public enum NavigationItem: Hashable, Identifiable {
    case dashboard
    case favorites
    case history
    case tool(String) // Tool ID from ToolCatalog
    case settings

    public var id: String {
        switch self {
        case .dashboard: return "dashboard"
        case .favorites: return "favorites"
        case .history: return "history"
        case .tool(let id): return id
        case .settings: return "settings"
        }
    }
}

@MainActor
public final class AppNavigationState: ObservableObject {
    @Published public var selectedItem: NavigationItem? = .dashboard
    @Published public var searchQuery: String = ""
    @Published public var droppedFilesForAction: [URL] = []

    public init() {}

    public func navigateTo(toolID: String) {
        selectedItem = .tool(toolID)
    }

    public func navigateToDashboard() {
        selectedItem = .dashboard
    }

    public func navigateToSettings() {
        selectedItem = .settings
    }
}

