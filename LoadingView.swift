

import SwiftUI

struct LoadingView: View {
    @Binding var showHome: Bool
    
    var body: some View {
        ZStack {
            // Background color
            Color(red: 0.97, green: 0.92, blue: 0.86)
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                Text("Como Se Dice ")
                    .font(Font.custom("IndieFlower-Regular", size: 37))
                    .foregroundStyle(Color.black)
                
                .frame(height: 0)
                
                Image("globe")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 220)
                
                LoadingDots()
                    .offset(y: 20)
            }
        }
    }
}
