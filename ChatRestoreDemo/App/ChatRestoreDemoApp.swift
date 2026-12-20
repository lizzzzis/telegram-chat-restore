import SwiftUI

@main struct ChatRestoreDemoApp: App {
    var body: some Scene {
        WindowGroup {
            CRRoot(movie:ProcessInfo.processInfo.arguments.contains("-film"))
        }
    }
}
