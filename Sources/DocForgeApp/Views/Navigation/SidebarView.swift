import SwiftUI
import DocForgeKit

public struct SidebarView: View {
    @EnvironmentObject var navState: AppNavigationState

    public init() {}

    public var body: some View {
        List(selection: $navState.selectedItem) {
            // Overview Section
            Section("Overview") {
                NavigationLink(value: NavigationItem.dashboard) {
                    Label("Dashboard", systemImage: "square.grid.2x2.fill")
                }
            }

            // PDF Tools Section
            Section("PDF Tools") {
                NavigationLink(value: NavigationItem.tool("pdf.merge")) {
                    Label("Merge PDF", systemImage: "plus.rectangle.on.rectangle")
                }
                NavigationLink(value: NavigationItem.tool("pdf.split")) {
                    Label("Split PDF", systemImage: "scissors")
                }
                NavigationLink(value: NavigationItem.tool("pdf.organizer")) {
                    Label("Page Organizer", systemImage: "square.grid.3x3.fill")
                }
                NavigationLink(value: NavigationItem.tool("pdf.compress")) {
                    Label("Compress PDF", systemImage: "arrow.down.right.and.arrow.up.left")
                }
                NavigationLink(value: NavigationItem.tool("pdf.watermark")) {
                    Label("Watermark & Numbers", systemImage: "shield.lefthalf.filled")
                }
                NavigationLink(value: NavigationItem.tool("pdf.security")) {
                    Label("Protect & Unlock", systemImage: "lock.fill")
                }
                NavigationLink(value: NavigationItem.tool("pdf.metadata")) {
                    Label("Edit Metadata", systemImage: "info.circle")
                }
                NavigationLink(value: NavigationItem.tool("pdf.compare")) {
                    Label("Compare PDFs", systemImage: "square.split.2x1")
                }
            }

            // Office Tools Section
            Section("Office & Documents") {
                NavigationLink(value: NavigationItem.tool("office.word")) {
                    Label("Word to PDF", systemImage: "doc.text.fill")
                }
                NavigationLink(value: NavigationItem.tool("office.powerpoint")) {
                    Label("PowerPoint to PDF", systemImage: "play.rectangle.fill")
                }
                NavigationLink(value: NavigationItem.tool("office.excel")) {
                    Label("Excel to PDF & CSV", systemImage: "tablecells.fill")
                }
            }

            // Image Tools Section
            Section("Image Tools") {
                NavigationLink(value: NavigationItem.tool("image.toPdf")) {
                    Label("Images to PDF", systemImage: "photo.on.rectangle.angled")
                }
                NavigationLink(value: NavigationItem.tool("image.converter")) {
                    Label("Image Converter", systemImage: "photo.stack")
                }
                NavigationLink(value: NavigationItem.tool("pdf.toImage")) {
                    Label("PDF to Images", systemImage: "arrow.triangle.2.circlepath.doc.on.clipboard")
                }
            }

            // Vision OCR Section
            Section("OCR & Extraction") {
                NavigationLink(value: NavigationItem.tool("ocr.text")) {
                    Label("OCR Text Extractor", systemImage: "text.viewfinder")
                }
                NavigationLink(value: NavigationItem.tool("ocr.searchablePdf")) {
                    Label("Searchable PDF", systemImage: "doc.badge.gearshape")
                }
            }

            // Batch Processing Section
            Section("Bulk Operations") {
                NavigationLink(value: NavigationItem.tool("batch.process")) {
                    Label("Batch Processing", systemImage: "square.stack.3d.up.fill")
                }
            }

            // Settings Section
            Section {
                NavigationLink(value: NavigationItem.settings) {
                    Label("Settings", systemImage: "gearshape")
                }
            }
        }
        .listStyle(.sidebar)
        .frame(minWidth: 220)
    }
}

