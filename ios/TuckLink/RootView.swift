import SwiftUI

enum AppTab: Hashable {
    case home
    case links
    case settings
}

struct RootView: View {
    @State private var selectedTab: AppTab = .home

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView(selectedTab: $selectedTab)
                .tabItem { Label("Inicio", systemImage: "house.fill") }
                .tag(AppTab.home)

            LinksView()
                .tabItem { Label("Enlaces", systemImage: "link") }
                .tag(AppTab.links)

            SettingsView()
                .tabItem { Label("Ajustes", systemImage: "gearshape.fill") }
                .tag(AppTab.settings)
        }
        .tint(Theme.blue)
    }
}
