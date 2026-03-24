import SwiftUI
import BeastLocatorShared

@main
struct BeastLocatorApp: App {
    init() {
        AppRuntime.prepareHostedLaunchIfNeeded()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
