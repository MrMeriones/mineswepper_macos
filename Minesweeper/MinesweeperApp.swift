import SwiftUI

@main
struct MinesweeperApp: App {
    var body: some Scene {
        WindowGroup {
            GameView()
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 560, height: 680)
    }
}
