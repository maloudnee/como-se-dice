import SwiftUI

struct HomeView : View {
    var body : some View {
        ZStack {
            Color(red: 0.97, green: 0.92, blue: 0.86)
                .ignoresSafeArea()
            
            TabView {
                ProfileTab()
                    .tabItem {
                        Image(systemName: "person.crop.circle")
                            .foregroundColor(.green)
                        Text("Profile")
                    }
                
                TranslateView()
                    .tabItem {
                        Image(systemName: "translate")
                            .foregroundColor(.green)
                        Text("Translate")
                    }
                
                StudyView()
                    .tabItem {
                        Image(systemName: "book")
                            .foregroundColor(.green)
                        Text("Study")
                    }
            }
        }
    }
    #Preview {
        StudyView()
            .environmentObject(StudyStore())
    }
}
