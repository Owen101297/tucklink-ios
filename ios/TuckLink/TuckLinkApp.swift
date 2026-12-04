import SwiftUI

@main
struct TuckLinkApp: App {
    @StateObject private var store = Store()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .tint(Theme.blue)
        }
    }
}
