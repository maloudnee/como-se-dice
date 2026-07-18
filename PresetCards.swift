import Foundation

// MARK: - Flashcard Model

struct Flashcard: Identifiable, Codable {
    let id: UUID
    var term: String
    var pronunciation: String?
    var englishPronunciation: String?
    var definition: String
    var category: String
    var language: String
    var isCustom: Bool
    var culturalNote: String?
    var dialectNote: String?
    var imagePath: String?
    var drawingData: Data?

    init(
        id: UUID = UUID(),
        term: String,
        pronunciation: String? = nil,
        englishPronunciation: String? = nil,
        definition: String,
        category: String,
        language: String,
        isCustom: Bool = false,
        culturalNote: String? = nil,
        dialectNote: String? = nil,
        imagePath: String? = nil,
        drawingData: Data? = nil
    ) {
        self.id = id
        self.term = term
        self.pronunciation = pronunciation
        self.englishPronunciation = englishPronunciation
        self.definition = definition
        self.category = category
        self.language = language
        self.isCustom = isCustom
        self.culturalNote = culturalNote
        self.dialectNote = dialectNote
        self.imagePath = imagePath
        self.drawingData = drawingData
    }
}

// MARK: - Flashcard Reversal

extension Flashcard {
    func reversed() -> Flashcard {
        return Flashcard(
            id: self.id,
            term: self.definition,
            pronunciation: self.englishPronunciation,
            englishPronunciation: self.pronunciation,
            definition: self.term,
            category: self.category,
            language: "English → \(self.language)",
            isCustom: false,
            culturalNote: self.culturalNote,
            dialectNote: self.dialectNote
        )
    }
}

// MARK: - Flashcard Deck

struct FlashcardDeck: Identifiable, Codable {
    let id: UUID
    var name: String
    var language: String
    var cards: [Flashcard]
    var isCustom: Bool

    init(id: UUID = UUID(), name: String, language: String, cards: [Flashcard], isCustom: Bool = false) {
        self.id = id
        self.name = name
        self.language = language
        self.cards = cards
        self.isCustom = isCustom
    }
}

// MARK: - PresetCards

struct PresetCards {

    static let allLanguages: [String] = [
        "Haitian Creole", "French", "Spanish", "Vietnamese",
        "Mandarin", "Japanese", "Korean", "Arabic", "Tagalog", "English"
    ]

    static var allCards: [Flashcard] {
        haitianCreole + french + spanish + vietnamese +
        mandarin + japanese + korean + arabic + tagalog + english
    }

    static func cards(for language: String) -> [Flashcard] {
        allCards.filter { $0.language == language }
    }

    static func cards(for language: String, category: String) -> [Flashcard] {
        allCards.filter { $0.language == language && $0.category == category }
    }

    static var allDecks: [FlashcardDeck] {
        allLanguages.map { language in
            FlashcardDeck(
                name: "\(language) Essentials",
                language: language,
                cards: cards(for: language),
                isCustom: false
            )
        }
    }

    static func reversedDeck(for language: String) -> FlashcardDeck {
        let reversed = cards(for: language).map { $0.reversed() }
        return FlashcardDeck(
            name: "English via \(language)",
            language: "English → \(language)",
            cards: reversed,
            isCustom: false
        )
    }

    static let allCategories: [String] = [
        "Greetings & Farewells",
        "Food & Eating",
        "Shopping",
        "Emergency & Health",
        "Home & Family",
        "Feelings & Emotions",
        "Travel & Transportation",
        "School & Work"
    ]
    
    static func nativeMatch(forEnglishTerm term: String, in targetLanguage: String) -> Flashcard? {
           guard allLanguages.contains(targetLanguage), targetLanguage != "English" else { return nil }
           let needle = term.lowercased().trimmingCharacters(in: .whitespaces)
           guard !needle.isEmpty else { return nil }

           let candidates = cards(for: targetLanguage)

           // match first
           if let exact = candidates.first(where: {
               $0.definition.lowercased().trimmingCharacters(in: .whitespaces) == needle
           }) { return exact }

           // Prefix match: definition starts with the term
           if let prefix = candidates.first(where: {
               $0.definition.lowercased().hasPrefix(needle)
           }) { return prefix }

           // Contains match: definition contains the term as a word
           if let contains = candidates.first(where: {
               $0.definition.lowercased().contains(needle)
           }) { return contains }

           return nil
       }
}
