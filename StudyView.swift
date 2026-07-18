import SwiftUI

// MARK: - Study View

struct StudyView: View {
    @EnvironmentObject var store: StudyStore
    @State private var selectedLanguage: String = ""
    @State private var selectedTab: StudyTab = .flashcards
    @State private var learningLanguages: [String] = []

    enum StudyTab: String, CaseIterable {
        case flashcards = "Flashcards"
        case matching   = "Matching"
        case creative   = "Creative"
        case quiz       = "Quiz"

        var icon: String {
            switch self {
            case .flashcards: return "rectangle.stack.fill"
            case .matching:   return "puzzlepiece.fill"
            case .creative:   return "pencil.and.outline"
            case .quiz:       return "checkmark.circle.fill"
            }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.97, green: 0.92, blue: 0.86).ignoresSafeArea()

                VStack(spacing: 0) {
                    if learningLanguages.isEmpty {
                        emptyLanguageView
                    } else {
                        VStack(spacing: 16) {
                            languagePicker
                            tabPicker
                        }
                        .padding(.top, 16)
                        .padding(.bottom, 8)

                        Divider()

                        if selectedLanguage.isEmpty {
                            selectLanguagePrompt
                        } else {
                            switch selectedTab {
                            case .flashcards:
                                FlashcardStudySection(language: selectedLanguage)
                            case .matching:
                                MatchingView(language: selectedLanguage)
                            case .creative:
                                CreativeZoneView()
                            case .quiz:
                                QuizView(language: selectedLanguage)
                            }
                        }
                    }
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.large)
            .toolbarColorScheme(.light, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Study")
                        .font(.system(size: 23, weight: .bold))
                        .foregroundColor(.black)
                }
            }
            .onAppear { loadLanguages() }
        }
    }

    var languagePicker: some View {
        ScrollView(.horizontal, showsIndicators: true) {
            HStack(spacing: 10) {
                ForEach(learningLanguages, id: \.self) { language in
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedLanguage = language
                        }
                    } label: {
                        Text(language)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(selectedLanguage == language ? .white : .blue)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(selectedLanguage == language ? Color.blue : Color.blue.opacity(0.1))
                            .cornerRadius(20)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 24)
        }
    }

    var tabPicker: some View {
        HStack(spacing: 0) {
            ForEach(StudyTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { selectedTab = tab }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.icon).font(.system(size: 18))
                        Text(tab.rawValue).font(.system(size: 11, weight: .medium))
                    }
                    .foregroundColor(selectedTab == tab ? .blue : .gray)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(selectedTab == tab ? Color.blue.opacity(0.1) : Color.clear)
                    .cornerRadius(10)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 24)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.6))
                .padding(.horizontal, 20)
        )
    }

    var emptyLanguageView: some View {
        VStack(spacing: 16) {
            Image(systemName: "globe").font(.system(size: 52)).foregroundColor(.blue.opacity(0.4))
            Text("No languages yet").font(.system(size: 20, weight: .bold))
            Text("Add a language on your profile page to start studying")
                .font(.subheadline)
                .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                .multilineTextAlignment(.center).padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    var selectLanguagePrompt: some View {
        VStack(spacing: 12) {
            Image(systemName: "hand.tap.fill").font(.system(size: 36)).foregroundColor(.blue.opacity(0.4))
            Text("Select a language above")
                .font(.system(size: 17, weight: .medium))
                .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    func loadLanguages() {
        if let data = UserDefaults.standard.data(forKey: "userProfile"),
           let profile = try? JSONDecoder().decode(UserProfile.self, from: data) {
            learningLanguages = profile.learningLanguages
            if selectedLanguage.isEmpty, let first = learningLanguages.first {
                selectedLanguage = first
            }
        }
    }
}

// MARK: - Flashcard Study Section

struct FlashcardStudySection: View {
    @EnvironmentObject var store: StudyStore
    let language: String

    @State private var reviewCards: [Flashcard] = []
    @State private var reviewCategory = ""
    @State private var showReview = false
    @State private var customCategories: [CustomCategory] = []

    let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
    
    var allCategories: [String] {
        let customs = customCategories
            .map { $0.name }
            .filter { store.cards(for: language, category: $0).count > 0 }
        return PresetCards.allCategories + customs
    }

    var body: some View {
        ScrollView(showsIndicators: true) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Choose a category")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                    .padding(.horizontal, 24)
                    .padding(.top, 16)

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(allCategories, id: \.self) { category in
                        let cards = store.cards(for: language, category: category)
                        CategoryStudyCard(
                            category: category,
                            cardCount: cards.count,
                            color: categoryColor(for: category)
                        ) {
                            reviewCards = cards
                            reviewCategory = category
                            showReview = true
                        }
                        .disabled(cards.count == 0)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .onAppear { customCategories = CustomCategoryStore.load() }
        .navigationDestination(isPresented: $showReview) {
            FlipCardReviewView(cards: reviewCards, language: language, category: reviewCategory)
        }
    }
}

// MARK: - Category Study Card

struct CategoryStudyCard: View {
    let category: String
    let cardCount: Int
    let color: Color
    let onTap: () -> Void

    var icon: String {
        switch category {
        case "Greetings & Farewells": return "hand.wave.fill"
        case "Food & Eating":         return "fork.knife"
        case "Shopping":              return "bag.fill"
        case "Emergency & Health":    return "cross.fill"
        case "Home & Family":         return "house.fill"
        case "Feelings & Emotions":   return "heart.fill"
        case "Travel & Transportation": return "airplane.up.right.app.fill"
        case "School & Work":         return "book.fill"
        default:                      return "rectangle.stack.fill"
        }
    }

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: icon).font(.system(size: 22)).foregroundColor(.white)
                    Spacer()
                    Text("\(cardCount)").font(.system(size: 13, weight: .bold)).foregroundColor(.white.opacity(0.85))
                }
                Spacer()
                Text(category).font(.system(size: 14, weight: .bold)).foregroundColor(.white).lineLimit(2)
                Text("cards").font(.system(size: 11)).foregroundColor(.white.opacity(0.75))
            }
            .padding(16)
            .frame(height: 120)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(LinearGradient(colors: [color, color.opacity(0.75)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .cornerRadius(16)
            .shadow(color: color.opacity(0.35), radius: 6, y: 3)
        }
        .buttonStyle(.plain)
    }
}
