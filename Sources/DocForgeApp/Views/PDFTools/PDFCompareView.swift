import SwiftUI
import DocForgeKit

public struct PDFCompareView: View {
    @EnvironmentObject var navState: AppNavigationState
    @StateObject private var viewModel = PDFViewModel()

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                HStack(spacing: 12) {
                    Image(systemName: "square.split.2x1")
                        .font(.title)
                        .foregroundColor(.red)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Compare PDFs")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("Find page count and textual differences between two PDF versions.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }

                // Two File Selection Cards
                HStack(spacing: 20) {
                    // Document A
                    VStack(alignment: .leading, spacing: 10) {
                        Text("First PDF (Original)")
                            .font(.headline)

                        if let docA = viewModel.compareDocA {
                            HStack {
                                Image(systemName: "doc.fill")
                                    .foregroundColor(.red)
                                Text(docA.lastPathComponent)
                                    .lineLimit(1)
                                Spacer()
                                Button("Change") { viewModel.compareDocA = nil }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                            }
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .controlBackgroundColor)))
                        } else {
                            FilePickerButton(
                                title: "Select First PDF...",
                                iconName: "doc",
                                allowedContentTypes: [.pdf],
                                allowsMultipleSelection: false
                            ) { urls in
                                viewModel.compareDocA = urls.first
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor).opacity(0.6)))

                    // Document B
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Second PDF (Modified)")
                            .font(.headline)

                        if let docB = viewModel.compareDocB {
                            HStack {
                                Image(systemName: "doc.fill")
                                    .foregroundColor(.red)
                                Text(docB.lastPathComponent)
                                    .lineLimit(1)
                                Spacer()
                                Button("Change") { viewModel.compareDocB = nil }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                            }
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .controlBackgroundColor)))
                        } else {
                            FilePickerButton(
                                title: "Select Second PDF...",
                                iconName: "doc",
                                allowedContentTypes: [.pdf],
                                allowsMultipleSelection: false
                            ) { urls in
                                viewModel.compareDocB = urls.first
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor).opacity(0.6)))
                }

                if viewModel.compareDocA != nil && viewModel.compareDocB != nil {
                    Button(action: viewModel.executeCompare) {
                        Label("Compare Documents Now", systemImage: "arrow.left.arrow.right")
                            .frame(minWidth: 160)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }

                // Comparison Results Table
                if let diff = viewModel.comparisonResult {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("Comparison Summary")
                                .font(.title3)
                                .fontWeight(.bold)
                            Spacer()
                            Text(diff.arePageCountsEqual ? "Equal Page Counts (\(diff.pageCountA))" : "Page Count Difference (\(diff.pageCountA) vs \(diff.pageCountB))")
                                .font(.subheadline)
                                .foregroundColor(diff.arePageCountsEqual ? .secondary : .orange)
                        }

                        VStack(spacing: 8) {
                            ForEach(diff.pageDiffs) { pDiff in
                                HStack(spacing: 12) {
                                    Text("Page \(pDiff.id)")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .frame(width: 60, alignment: .leading)

                                    Image(systemName: pDiff.textMatches ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                        .foregroundColor(pDiff.textMatches ? .green : .orange)

                                    Text(pDiff.diffSummary)
                                        .font(.subheadline)
                                        .foregroundColor(pDiff.textMatches ? .secondary : .primary)

                                    Spacer()
                                }
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Color(nsColor: .controlBackgroundColor)))
                            }
                        }
                    }
                    .padding(20)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor).opacity(0.5)))
                }
            }
            .padding(32)
        }
        .overlay(ProgressOverlay(status: viewModel.status))
    }
}

