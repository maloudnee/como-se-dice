import SwiftUI

struct ContentView: View {
    @State private var showHome = false
    var body: some View {
        ZStack {
            if (showHome) {
                HomeView()
                    .transition(.opacity)
            } else {
                LoadingView(showHome: $showHome)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.9), value: showHome)
        .task {
            try? await Task.sleep(nanoseconds: 1_300_000_000)
            showHome = true
        }
    }
}
