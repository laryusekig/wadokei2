import SwiftUI

@main
struct WadokeiWatchApp: App {
    var body: some Scene {
        WindowGroup {
            MainTabView() // ContentViewから MainTabView に変更
        }
    }
}
