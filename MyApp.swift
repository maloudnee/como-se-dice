import SwiftUI

@main
struct MyApp: App {
    @StateObject var store = StudyStore()
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
