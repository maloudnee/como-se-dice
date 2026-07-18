import SwiftUI

struct ProfileTab : View {
    
    @AppStorage("profileExists") private var profileExists: Bool = false
    
    var body: some View {
        if profileExists {
            ProfileView()
        } else {
            CreateProfileView()
        }
    }
}
