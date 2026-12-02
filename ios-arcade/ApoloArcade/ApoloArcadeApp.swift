import SwiftUI

@main
struct ApoloArcadeApp: App {
    @StateObject private var store = GameStore()

    var body: some Scene {
        WindowGroup {
            LibraryView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
                .tint(Color(hex: "#7C5CFF"))
        }
    }
}
