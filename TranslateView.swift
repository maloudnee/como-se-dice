import SwiftUI

struct TranslateView: View {
    @EnvironmentObject var store: StudyStore
    @State private var query = ""
    @State private var selectedLanguageFilter = "All Languages"
    @State private var results: [Flashcard] = []
    @State private var selectedCard: Flashcard? = nil
    @FocusState private var searchFocused: Bool

    // From UserProfile — only show languages the user is learning
    @State private var learningLanguages: [String] = []

    var languageFilters: [String] {
        ["All Languages"] + learningLanguages
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.97, green: 0.92, blue: 0.86).ignoresSafeArea()

                VStack(spacing: 0) {

                    // MARK: Search bar
                    VStack(spacing: 12) {
                        HStack(spacing: 12) {
                            Image(systemName: "magnifyingglass")
                                .foregroundColor(.gray)
                                .font(.system(size: 17))
                            

                            TextField("", text: $query, prompt:
                                    Text("Search in English or \(selectedLanguageFilter)...")
                                    .foregroundColor(Color(red: 0.36, green: 0.36, blue: 0.36))
                                )
                                .font(.system(size: 16))
                                .foregroundStyle(.black)
                                .focused($searchFocused)
                                .autocorrectionDisabled()
                                .onChange(of: query) { _, _ in search() }

                            if !query.isEmpty {
                                Button {
                                    query = ""
                                    results = []
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.gray)
                                }
                            }
                        }
                        .padding(14)
                        .background(Color.white)
                        .cornerRadius(14)
                        .shadow(color: .black.opacity(0.06), radius: 6, y: 2)
                        .padding(.horizontal, 24)

                        // Language filter pills
                        ScrollView(.horizontal, showsIndicators: true) {
                            HStack(spacing: 8) {
                                ForEach(languageFilters, id: \.self) { lang in
                                    Button {
                                        selectedLanguageFilter = lang
                                        search()
                                    } label: {
                                        Text(lang)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundColor(selectedLanguageFilter == lang ? .white : .blue)
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 7)
                                            .background(
                                                selectedLanguageFilter == lang
                                                ? Color.blue
                                                : Color.blue.opacity(0.1)
                                            )
                                            .cornerRadius(20)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 24)
                        }
                        Image("RacoonxOtter")
                            .resizable()
                            .frame(width: 350, height: 350)
                    }
                    .padding(.top, 12)
                    .padding(.bottom, 12)

                    Divider()

                    // MARK: Results
                    if query.isEmpty {
                        emptyState
                    } else if results.isEmpty {
                        noResults
                    } else {
                        resultsList
                    }
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.large)
            .toolbarColorScheme(.light, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Translation")
                        .font(.system(size: 23, weight: .bold))
                        .foregroundColor(.black)
                }
            }
            .onAppear { loadLanguages() }
            .sheet(item: $selectedCard) { card in
                TranslateResultSheet(card: card)
            }
        }
    }

    // MARK: Results list
    var resultsList: some View {
        ScrollView(showsIndicators: true) {
            VStack(spacing: 0) {
                // Result count header
                HStack {
                    Text("\(results.count) result\(results.count == 1 ? "" : "s")")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                    Spacer()
                }
                .padding(.horizontal, 24)
                .padding(.top, 14)
                .padding(.bottom, 8)

                LazyVStack(spacing: 0) {
                    ForEach(results) { card in
                        Button {
                            selectedCard = card
                        } label: {
                            TranslateResultRow(card: card, query: query)
                        }
                        .buttonStyle(.plain)

                        if card.id != results.last?.id {
                            Divider().padding(.leading, 24)
                        }
                    }
                }
                .background(Color.white)
                .cornerRadius(16)
                .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
                .padding(.horizontal, 24)
                .padding(.bottom, 30)
            }
        }
    }

    // MARK: Empty state
    var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "translate")
                .font(.system(size: 52))
                .foregroundColor(.blue.opacity(0.3))
            Text("Search across all your flashcards")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.black)
            Text("Type a word in English or in any of your languages. We'll search your preset and custom cards.")
                .font(.subheadline)
                .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Spacer()
        }
    }

    // MARK: No results
    var noResults: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "questionmark.bubble.fill")
                .font(.system(size: 52))
                .foregroundColor(.gray.opacity(0.3))
            Text("No results found")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Color.black)
            Text("\(query) didn't match any cards.")
                .font(.subheadline)
                .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Text("Try searching in English or the native language.")
                .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                .font(.subheadline)
                .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Spacer()
        }
    }

    // MARK: Search logic
    func search() {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            results = []
            return
        }

        if selectedLanguageFilter == "All Languages" {
            results = store.translate(query: trimmed)
        } else {
            results = store.translate(query: trimmed, in: selectedLanguageFilter)
        }
    }

    func loadLanguages() {
        if let data = UserDefaults.standard.data(forKey: "userProfile"),
           let profile = try? JSONDecoder().decode(UserProfile.self, from: data) {
            learningLanguages = profile.learningLanguages
        }
    }
}

// MARK: - Result Row

struct TranslateResultRow: View {
    let card: Flashcard
    let query: String

    var body: some View {
        HStack(spacing: 14) {
            // Language + category color bar
            RoundedRectangle(cornerRadius: 3)
                .fill(categoryColor(for: card.category))
                .frame(width: 4)
                .frame(height: 52)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    // Highlight matching text
                    Text(card.term)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.black)

                    if let pron = card.pronunciation {
                        Text("/ \(pron) /")
                            .font(.system(size: 12))
                            .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                            .italic()
                    }
                }

                Text(card.definition)
                    .font(.system(size: 14))
                    .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                    .lineLimit(1)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(card.language)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(categoryColor(for: card.category))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(categoryColor(for: card.category).opacity(0.1))
                    .cornerRadius(6)

                if card.isCustom {
                    Text("Custom")
                        .font(.system(size: 10))
                        .foregroundColor(.orange)
                }
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 12))
                .foregroundColor(.gray.opacity(0.5))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }
}

// MARK: - Result Detail Sheet
// Shows full card detail when tapped

struct TranslateResultSheet: View {
    let card: Flashcard
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {

                    // Language + category
                    HStack(spacing: 8) {
                        Text(card.language)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(categoryColor(for: card.category))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(categoryColor(for: card.category).opacity(0.1))
                            .cornerRadius(8)

                        Text(card.category)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(categoryColor(for: card.category))
                            .cornerRadius(8)

                        if card.isCustom {
                            Text("Custom")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.orange)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color.orange.opacity(0.1))
                                .cornerRadius(8)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 8)

                    // Main card display
                    VStack(alignment: .leading, spacing: 12) {
                        // Term
                        VStack(alignment: .leading, spacing: 4) {
                            Text(card.language.uppercased())
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                                .tracking(1)
                            Text(card.term)
                                .font(.system(size: 32, weight: .heavy))
                                .foregroundColor(.black)
                            if let pron = card.pronunciation {
                                Text("/ \(pron) /")
                                    .font(.system(size: 16))
                                    .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                                    .italic()
                            }
                        }

                        Divider()

                        // Definition (English)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("ENGLISH")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                                .tracking(1)
                            Text(card.definition)
                                .font(.system(size: 26, weight: .bold))
                                .foregroundColor(.black)
                            if let engPron = card.englishPronunciation {
                                Text("/ \(engPron) /")
                                    .font(.system(size: 15))
                                    .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                                    .italic()
                            }
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white)
                    .cornerRadius(18)
                    .shadow(color: .black.opacity(0.06), radius: 8, y: 2)
                    .padding(.horizontal, 24)

                    // Cultural note
                    if let note = card.culturalNote {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Cultural Note", systemImage: "apple.meditate")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.green)
                            Text(note)
                                .font(.system(size: 15))
                                .foregroundColor(.black)
                                .lineSpacing(4)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.green.opacity(0.08))
                        .cornerRadius(14)
                        .padding(.horizontal, 24)
                    }

                    // Dialect note
                    if let note = card.dialectNote {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Regional Variations", systemImage: "map.fill")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.blue)
                            Text(note)
                                .font(.system(size: 15))
                                .foregroundColor(.black)
                                .lineSpacing(4)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.blue.opacity(0.08))
                        .cornerRadius(14)
                        .padding(.horizontal, 24)
                    }

                    Spacer().frame(height: 20)
                }
            }
            .background(Color(red: 0.97, green: 0.92, blue: 0.86).ignoresSafeArea())
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Translation")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundColor(.black)
                }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
