import SwiftUI
import AppKit
import DocForgeKit

@main
public struct DocForgeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    public init() {}

    public var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified)
        .commands {
            SidebarCommands()

            CommandGroup(replacing: .newItem) {
                Button("Open Documents...") {
                    let panel = NSOpenPanel()
                    panel.allowsMultipleSelection = true
                    panel.canChooseFiles = true
                    panel.canChooseDirectories = false
                    if panel.runModal() == .OK {
                        NotificationCenter.default.post(
                            name: NSNotification.Name("DocForge.OpenFilesNotification"),
                            object: nil,
                            userInfo: ["urls": panel.urls]
                        )
                    }
                }
                .keyboardShortcut("o", modifiers: .command)
            }

            CommandMenu("Tools") {
                Button("Merge PDF") {
                    // Navigate to merge
                }
                Button("Compress PDF") {
                    // Navigate to compress
                }
                Button("Visual Page Organizer") {
                    // Navigate to organizer
                }
                Divider()
                Button("OCR Text Extractor") {
                    // Navigate to OCR
                }
                Button("Batch Processing") {
                    // Navigate to batch
                }
            }
        }
    }
}

