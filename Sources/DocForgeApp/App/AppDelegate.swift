import AppKit
import DocForgeKit

public final class AppDelegate: NSObject, NSApplicationDelegate {
    public func applicationDidFinishLaunching(_ notification: Notification) {
        // App finished launching
    }

    public func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    public func application(_ application: NSApplication, open urls: [URL]) {
        // Handle files opened via drag onto Dock or Finder
        NotificationCenter.default.post(
            name: NSNotification.Name("DocForge.OpenFilesNotification"),
            object: nil,
            userInfo: ["urls": urls]
        )
    }
}

