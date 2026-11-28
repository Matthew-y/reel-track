import SwiftUI
import UIKit

/// 应用入口。Tab bar 外观在此统一配置：始终使用不透明底，滚动时不会透出内容。
@main
struct ReelTrackApp: App {
    @State private var store = AppStore()

    init() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(RTColor.tabBarSolid)
        appearance.shadowColor = UIColor(RTColor.separator)
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(store)
                .tint(RTColor.blue)
                .preferredColorScheme(store.appearance.colorScheme)
        }
    }
}
