import SwiftUI

struct UserProfile : Codable {
    var name: String
    var primaryLanguage: String
    var learningLanguages: [String]
    var ratings: [String: [String: Int]]
}

struct CreateProfile: View {
    @State private var name: String = ""
    @State private var selectedLanguage: String = ""
    @State private var languageLearning: String = ""
    @State private var rating: [String: [String: Int]] = [:]
    
    var parsedLanguages: [String] {
        languageLearning
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }
    
    var isFormComplete: Bool {
        guard !name.isEmpty && !selectedLanguage.isEmpty && !languageLearning.isEmpty else {
            return false
        }
        for language in parsedLanguages {
            for skill in ["Reading", "Comprehension", "Speaking"] {
                if (rating[language]?[skill] ?? 0) == 0 {
                    return false
                }
            }
        }
        return true
    }
    
    func saveProfile() {
        let profile = UserProfile(
            name: name,
            primaryLanguage: selectedLanguage,
            learningLanguages: parsedLanguages,
            ratings: rating
        )
        if let encoded = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(encoded, forKey: "userProfile")
            UserDefaults.standard.set(true, forKey: "profileExists")
        }
    }
    
    var body: some View {
        ZStack {
            Color(red: 0.97, green: 0.92, blue: 0.86)
                .ignoresSafeArea()
            
            ScrollView {
                
                VStack(spacing: 40) {
                    Text("Create Your Profile")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                        .frame(width: 340, alignment: .leading)
                    
                    VStack(spacing: 5) {
                        Text("Name")
                            .foregroundColor(.green)
                            .font(.title2)
                            .frame(width: 340, alignment: .leading)
                        TextField("", text: $name)
                            .foregroundColor(.blue)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 5)
                            .background(Color.white).cornerRadius(9)
                            .frame(width: 340, height: 50)
                    }
                    
                    VStack(spacing: 5) {
                        Text("Primary Language")
                            .foregroundColor(.green)
                            .font(.title2)
                            .frame(width: 340, alignment: .leading)
                        TextField("", text: $selectedLanguage)
                            .foregroundColor(.blue)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 5)
                            .background(Color.white).cornerRadius(9)
                            .frame(width: 340, height: 50)
                    }
                    
                    VStack(spacing: 5) {
                        Text("Languages you wish to learn")
                            .foregroundColor(.green)
                            .font(.title2)
                            .frame(width: 340, alignment: .leading)
                        TextField("Separate with commas", text: $languageLearning)
                            .foregroundStyle(Color.black)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 5)
                            .background(Color.white).cornerRadius(9)
                            .frame(width: 340, height: 50)
                    }
                    
                    if !parsedLanguages.isEmpty {
                        VStack(spacing: 10) {
                            Text("Rate Your Comfort Level")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundColor(.green)
                                .frame(width: 340, alignment: .leading)
                            
                            Text("1 star - I have no clue")
                                .foregroundStyle(Color.black)
                                .fontWeight(.medium)
                                .frame(width: 340, alignment: .leading)
                            
                            Text("5 stars - I'm completely comfortable")
                                .foregroundStyle(Color.black)
                                .fontWeight(.medium)
                                .frame(width: 340, alignment: .leading)
                            
                            VStack(spacing: 16) {
                                ForEach(parsedLanguages, id: \.self) { language in
                                    VStack(alignment: .leading, spacing: 12) {
                                        Text(language)
                                            .font(.headline)
                                            .fontWeight(.heavy)
                                            .foregroundColor(.green)
                                        
                                        ForEach(["Reading", "Comprehension", "Speaking"], id: \.self) { skill in
                                            VStack(alignment: .leading, spacing: 6) {
                                                Text(skill)
                                                    .font(.subheadline)
                                                    .fontWeight(.semibold)
                                                    .foregroundColor(.blue)
                                                
                                                HStack(spacing: 8) {
                                                    ForEach(1...5, id: \.self) { star in
                                                        Image(star <= (rating[language]?[skill] ?? 0) ? "colored-star" : "uncolored-star")
                                                            .resizable()
                                                            .frame(width: 40, height: 40)
                                                            .onTapGesture {
                                                                if rating[language] == nil {
                                                                    rating[language] = [:]
                                                                }
                                                                rating[language]?[skill] = star
                                                            }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                    .padding(16)
                                    .background(Color(red: 0.93, green: 0.86, blue: 0.81))
                                    .cornerRadius(13)
                                    .frame(width: 340)
                                }
                            }
                        }
                    }
                    
                    NavigationLink(destination: ProfileView()) {
                        Text("Continue")
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(isFormComplete ? Color.green : Color.gray)
                            .foregroundStyle(.white)
                            .cornerRadius(10)
                            .font(.headline)
                    }
                    .disabled(!isFormComplete)
                    .simultaneousGesture(TapGesture().onEnded {
                        saveProfile()
                    })
                    .padding(.bottom, 40)
                }
                .padding(.horizontal, 40)
                .padding(.top, 60)
                .frame(maxWidth: .infinity)
            }
        }
    }
}
