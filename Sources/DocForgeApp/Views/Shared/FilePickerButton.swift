import SwiftUI
import AppKit
import UniformTypeIdentifiers

public struct FilePickerButton: View {
    public let title: String
    public let iconName: String
    public let allowedContentTypes: [UTType]
    public let allowsMultipleSelection: Bool
    public let onFilesSelected: ([URL]) -> Void

    public init(
        title: String = "Select Files...",
        iconName: String = "plus.circle.fill",
        allowedContentTypes: [UTType] = [.data],
        allowsMultipleSelection: Bool = true,
        onFilesSelected: @escaping ([URL]) -> Void
    ) {
        self.title = title
        self.iconName = iconName
        self.allowedContentTypes = allowedContentTypes
        self.allowsMultipleSelection = allowsMultipleSelection
        self.onFilesSelected = onFilesSelected
    }

    public var body: some View {
        Button(action: openPanel) {
            Label(title, systemImage: iconName)
                .fontWeight(.medium)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.regular)
    }

    private func openPanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = allowsMultipleSelection
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = allowedContentTypes

        if panel.runModal() == .OK {
            onFilesSelected(panel.urls)
        }
    }
}

