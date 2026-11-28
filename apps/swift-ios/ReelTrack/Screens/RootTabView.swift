import SwiftUI
import UIKit

/// 4 Tab 外壳：每个 Tab 一个 NavigationStack，共用 Route 目的地。
struct RootTabView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var store = store

        TabView(selection: $store.selectedTab) {
            NavigationStack(path: $store.homePath) {
                HomeView()
                    .navigationDestination(for: Route.self) { route in
                        destination(for: route)
                    }
            }
            .rtColumnWidth()
            .tabItem { Label(RTTab.home.title, systemImage: RTTab.home.icon) }
            .tag(RTTab.home)

            NavigationStack(path: $store.seriesPath) {
                SeriesListView()
                    .navigationDestination(for: Route.self) { route in
                        destination(for: route)
                    }
            }
            .rtColumnWidth()
            .tabItem { Label(RTTab.series.title, systemImage: RTTab.series.icon) }
            .tag(RTTab.series)

            NavigationStack(path: $store.moviePath) {
                MovieListView()
                    .navigationDestination(for: Route.self) { route in
                        destination(for: route)
                    }
            }
            .rtColumnWidth()
            .tabItem { Label(RTTab.movie.title, systemImage: RTTab.movie.icon) }
            .tag(RTTab.movie)

            NavigationStack(path: $store.profilePath) {
                ProfileView()
                    .navigationDestination(for: Route.self) { route in
                        destination(for: route)
                    }
            }
            .rtColumnWidth()
            .tabItem { Label(RTTab.profile.title, systemImage: RTTab.profile.icon) }
            .tag(RTTab.profile)
        }
        .tint(RTColor.blue)
        .onChange(of: store.selectedTab) { _, _ in
            store.resetPaths()
        }
        // 启动校准 + 回到前台 / 系统改时间 / 跨过零点时重新校准
        .onAppear { store.refreshClock() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.refreshClock() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            store.refreshClock()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification).receive(on: RunLoop.main)) { _ in
            store.refreshClock()
        }
        #if DEBUG
        .modifier(ScreenshotHarness())
        #endif
    }

    @ViewBuilder
    private func destination(for route: Route) -> some View {
        switch route {
        case .series(let id):
            SeriesDetailView(seriesID: id)
        case .movie(let id):
            MovieDetailView(movieID: id)
        }
    }
}
