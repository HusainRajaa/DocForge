import SwiftUI
import DocForgeKit

public struct ToolCardView: View {
    public let tool: ToolDefinition
    public let isFavorite: Bool
    public let onSelect: () -> Void
    public let onToggleFavorite: () -> Void

    @State private var isHovered = false

    public init(
        tool: ToolDefinition,
        isFavorite: Bool,
        onSelect: @escaping () -> Void,
        onToggleFavorite: @escaping () -> Void
    ) {
        self.tool = tool
        self.isFavorite = isFavorite
        self.onSelect = onSelect
        self.onToggleFavorite = onToggleFavorite
    }

    public var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(categoryColor.opacity(0.12))
                            .frame(width: 40, height: 40)

                        Image(systemName: tool.iconName)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(categoryColor)
                    }

                    Spacer()

                    if let badge = tool.badge {
                        Text(badge)
                            .font(.system(size: 10, weight: .semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(Color.secondary.opacity(0.12)))
                            .foregroundColor(.secondary)
                    }

                    Button(action: onToggleFavorite) {
                        Image(systemName: isFavorite ? "star.fill" : "star")
                            .font(.system(size: 13))
                            .foregroundColor(isFavorite ? .yellow : .secondary.opacity(0.5))
                    }
                    .buttonStyle(.plain)
                    .help(isFavorite ? "Remove from Favorites" : "Add to Favorites")
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(tool.title)
                        .font(.headline)
                        .foregroundColor(.primary)

                    Text(tool.subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(isHovered ? categoryColor.opacity(0.4) : Color.primary.opacity(0.06), lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(isHovered ? 0.08 : 0.03), radius: isHovered ? 8 : 4, x: 0, y: isHovered ? 4 : 2)
            )
            .scaleEffect(isHovered ? 1.01 : 1.0)
            .animation(.easeOut(duration: 0.15), value: isHovered)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }

    private var categoryColor: Color {
        switch tool.category {
        case .pdf: return .red
        case .office: return .blue
        case .images: return .purple
        case .ocr: return .teal
        case .batch: return .orange
        }
    }
}

