import SwiftUI
import UniformTypeIdentifiers

public struct FileDropTarget<Content: View>: View {
    @State private var isTargeted = false
    public let onDrop: ([URL]) -> Void
    public let content: () -> Content

    public init(
        onDrop: @escaping ([URL]) -> Void,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.onDrop = onDrop
        self.content = content
    }

    public var body: some View {
        content()
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isTargeted ? Color.accentColor : Color.clear, lineWidth: 2)
                    .background(isTargeted ? Color.accentColor.opacity(0.06) : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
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
                        onDrop(loadedURLs)
                    }
                }
                return true
            }
    }
}
