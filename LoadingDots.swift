
import SwiftUI

struct LoadingDots : View {
    @State private var phase: Int = 0
    
    var body: some View {
    
        HStack (spacing: 8) {
            dot(active: phase == 0)
            dot(active: phase == 1)
            dot(active: phase == 2)
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 350_000_000)
                phase = (phase + 1) % 3
            }
        }
    }
}

private func dot(active: Bool) -> some View {
    Circle ()
        .foregroundStyle(Color.black)
        .frame(width: 8, height: 8)
        .opacity(active ? 0.8 : 0.2)
        .scaleEffect(active ? 1 : 0.5)
        .animation(.easeInOut(duration: 0.25), value: active)
}
