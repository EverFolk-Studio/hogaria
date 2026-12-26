import SwiftUI

@main
struct HogariaApp: App {
    @State private var store = HouseStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
        }
    }
}
