import SwiftUI

struct CreateProfileView: View {
    private static let welcome = [
        "Welcome! Let's bridge the gap between language barriers!",
        "Bienvenue! Maintenant, nous allons construire un pont entre les barrières linguistiques!",
        "Bienvenido! Ahora, vamos a construir un puente entre las barreras lingüísticas!",
        "Willkomen! Jetzt bauen wir einen Brücken zwischen den sprachlichen Grenzen!",
        "いらっしゃいませ! 言語のギャップを埋めてください!",
        "환영! 언어의 갭을埋めて주세요!",
        "欢迎! 语言的갭을埋めて주세요!",
        "Chào mừng! Hãy điền vào khoảng trống!",
    ]
    
    @State private var index = 0
    
    var body: some View {
        
        NavigationStack {
            
            ZStack {
                
                Color(red: 0.97, green: 0.92, blue: 0.86)
                    .ignoresSafeArea()
                
                VStack(alignment: .leading) {
                    
                    Text(Self.welcome.isEmpty ? "Welcome!" : Self.welcome[index])
                        .font(.system(size: 27, weight: .bold, design: .default))
                        .foregroundStyle(Color(.black))
                        .multilineTextAlignment(.center)
                        .padding(.top, -275)
                        .padding(.horizontal, 32)
                        .animation(.easeInOut(duration: 0.7), value: index)
                    
                }
                .frame(width: UIScreen.main.bounds.width, height: UIScreen.main.bounds.height)
                .task(id: index) {
                    guard !Self.welcome.isEmpty else { return }
                    
                    try? await Task.sleep(for: .seconds(2))
                    index = (index + 1) % Self.welcome.count
                }
                
                VStack(spacing: 55) {
                    Image("otter")
                        .resizable()
                        .padding(.horizontal, 32)
                        .frame(width: 275, height: 256)
                        .padding(.top, 125)
                    
                    NavigationLink(destination: CreateProfile()) {
                        Text("Create Profile")
                            .font(.system(size: 24, weight: .bold, design: .default))
                            .foregroundColor(.white)
                            .padding(.horizontal, 32)
                            .padding(.vertical, 12)
                            .background(Color.green)
                            .cornerRadius(12)
                    }
                }
            }
        }
    }
}
