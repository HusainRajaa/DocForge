import SwiftUI
import DocForgeKit

public struct ContentView: View {
    @StateObject private var navState = AppNavigationState()

    public init() {}

    public var body: some View {
        NavigationSplitView {
            SidebarView()
        } detail: {
            detailView
        }
        .environmentObject(navState)
        .frame(minWidth: 950, minHeight: 650)
    }

    @ViewBuilder
    private var detailView: some View {
        switch navState.selectedItem {
        case .dashboard, .none:
            DashboardView()

        case .favorites, .history:
            DashboardView()

        case .tool(let id):
            switch id {
            case "pdf.merge":
                PDFMergeView()
            case "pdf.split":
                PDFSplitView()
            case "pdf.organizer":
                PDFOrganizerView()
            case "pdf.compress":
                PDFCompressView()
            case "pdf.watermark":
                PDFWatermarkView()
            case "pdf.security":
                PDFSecurityView()
            case "pdf.metadata":
                PDFMetadataView()
            case "pdf.compare":
                PDFCompareView()

            case "office.word", "office.powerpoint", "office.excel":
                OfficeConverterView()

            case "image.toPdf":
                ImageToPDFView()
            case "image.converter", "pdf.toImage":
                ImageConverterView()

            case "ocr.text", "ocr.searchablePdf":
                OCRWorkspaceView()

            case "batch.process":
                BatchProcessingView()

            default:
                DashboardView()
            }

        case .settings:
            SettingsView()
        }
    }
}

