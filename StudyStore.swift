import Foundation
import SwiftUI

// MARK: - Quiz Result

struct QuizResult: Codable, Identifiable {
    let id: UUID
    let date: Date
    let language: String
    let category: String
    let score: Int
    let totalQuestions: Int
    let correct: Int

    init(language: String, category: String, correct: Int, total: Int) {
        self.id = UUID()
        self.date = Date()
        self.language = language
        self.category = category
        self.correct = correct
        self.totalQuestions = total
        self.score = total > 0 ? Int(Double(correct) / Double(total) * 100) : 0
    }
}

// MARK: - Matching Game Results
struct MatchingResult: Codable, Identifiable {
    let id: UUID
    let date: Date
    let language: String
    let category: String
    let timeSeconds: Int
    let timeScore: Double
    
    init(language: String, category: String, timeSeconds: Int) {
        self.id = UUID()
        self.date = Date()
        self.language = language
        self.category = category
        self.timeSeconds = timeSeconds
        switch timeSeconds {
            case ..<60 : self.timeScore = 100
            case 60..<120 : self.timeScore = 75
            case 120..<180 : self.timeScore = 50
            default: self.timeScore = 25
        }
    }
}

// MARK: - Data Entry
struct DataEntry: Codable, Identifiable {
    let id: UUID
    let date: Date
    let language: String
    let category: String
    let quizScore: Double
    let matchScore: Double?
    let comfortStars: Int
    let total: Double
    
    init(language: String, category: String, quizScore: Double, matchScore: Double?, comfortStars: Int) {
        self.id = UUID()
        self.date = Date()
        self.language = language
        self.category = category
        self.quizScore = quizScore
        self.matchScore = matchScore
        self.comfortStars = comfortStars
        
        let score = Double(comfortStars) / 5.0 * 100.0
        if let matching = matchScore {
            self.total = (quizScore * 0.40) + (matching * 0.25) + (score * 0.35)
        } else {
            self.total = (quizScore * 0.53) + (score * 0.47)
        }
    }
}
// MARK: - Study Store

@MainActor
class StudyStore: ObservableObject {

    // MARK: Published state
    @Published var customCards: [Flashcard] = []
    @Published var quizHistory: [QuizResult] = []
    @Published var matchHistory: [MatchingResult] = []
    @Published var dataHistory: [DataEntry] = []

    // MARK: Init
    init() {
        loadAll()
    }

    // MARK: - Cards

    func allCards(for language: String) -> [Flashcard] {
        PresetCards.cards(for: language) + customCards.filter { $0.language == language }
    }

    func cards(for language: String, category: String) -> [Flashcard] {
        PresetCards.cards(for: language, category: category) +
        customCards.filter { $0.language == language && $0.category == category }
    }

    func saveCustomCard(_ card: Flashcard) {
        customCards.append(card)
        save(customCards, key: "customCards")
    }

    func deleteCustomCard(_ card: Flashcard) {
        customCards.removeAll { $0.id == card.id }
        save(customCards, key: "customCards")
    }

    // MARK: - Quiz Results

    func saveQuizResult(_ result: QuizResult) {
        quizHistory.append(result)
        save(quizHistory, key: "quizHistory")
    }

    // MARK: - Match Results
    func saveMatchResult(_ result: MatchingResult) {
        matchHistory.append(result)
        save(matchHistory, key: "matchHistory")
        backfillData(language: result.language, category: result.category, matchingScore: result.timeScore)
    }
    
    func backfillData(language: String, category: String, matchingScore: Double) {
        var changed = false
        for i in dataHistory.indices {
            let d = dataHistory[i]
            guard d.language == language, d.category == category, d.matchScore == nil else { continue }
            dataHistory[i] = DataEntry(
                language: d.language, category: d.category, quizScore: d.quizScore, matchScore: matchingScore, comfortStars: d.comfortStars
            )
            changed = true
        }
        if changed { save(dataHistory, key: "dataHistory")}
    }
    
    // MARK: - Data Entry
    func saveDataEntry(language: String, category: String, quizScore: Double, comfortStars: Int) {
        
        let latestmatch = matchHistory
            .filter{ $0.language == language && $0.category == category }
            .sorted{ $0.date > $1.date}
            .first
        
        let entry = DataEntry(
            language: language, category: category,quizScore: quizScore, matchScore: latestmatch?.timeScore, comfortStars: comfortStars
        )
        dataHistory.append(entry)
        save(dataHistory, key: "dataHistory")
    }

    // MARK: - "Preparedness" Data

    func preparednessScore(for language: String) -> Double {
        let categories = PresetCards.allCategories
        var categoryScores: [Double] = []
        
        for category in categories {
            if let latest = dataHistory
                .filter( { $0.language == language && $0.category == category } )
                .sorted(by: { $0.date > $1.date }).first {
                categoryScores.append(latest.total)
            } else if let latestQuiz = quizHistory
                .filter( {$0.language == language && $0.category == category} )
                .sorted(by: { $0.date > $1.date }).first {
                categoryScores.append(Double(latestQuiz.score))
            }
        }
        guard !categoryScores.isEmpty else { return 0 }
        return categoryScores.reduce(0, +) / Double(categoryScores.count)
    }

    // Per-category breakdown for the profile bars
    func categoryScores(for language: String) -> [String: Double] {
        var result: [String: Double] = [:]
        for category in PresetCards.allCategories {
            if let latest = quizHistory
                .filter({ $0.language == language && $0.category == category })
                .sorted(by: { $0.date > $1.date })
                .first {
                result[category] = Double(latest.score)
            }
        }
        return result
    }
        
        func dataEntries(for language: String) -> [DataEntry] {
            dataHistory
                .filter { $0.language == language}
                .sorted { $0.date < $1.date }
        }

    // MARK: - Translate
    // Searches all preset + custom cards across all languages
    // Returns cards whose term or definition matches the query

    func translate(query: String) -> [Flashcard] {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return [] }
        let q = query.lowercased()
        let allPreset = PresetCards.allCards
        let allCustom = customCards
        return (allPreset + allCustom).filter {
            $0.term.lowercased().contains(q) ||
            $0.definition.lowercased().contains(q)
        }
    }

    // Translate scoped to a specific language
    func translate(query: String, in language: String) -> [Flashcard] {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return [] }
        let q = query.lowercased()
        return allCards(for: language).filter {
            $0.term.lowercased().contains(q) ||
            $0.definition.lowercased().contains(q)
        }
    }

    // MARK: - Persistence

    private func save<T: Encodable>(_ value: T, key: String) {
        if let encoded = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(encoded, forKey: key)
        }
    }

    private func load<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }
    
    private func loadAll() {
        customCards = load([Flashcard].self, key: "customCards") ?? []
        quizHistory = load([QuizResult].self, key: "quizHistory") ?? []
        matchHistory = load([MatchingResult].self, key: "matchHistory") ?? []
        dataHistory = load([DataEntry].self, key: "dataHistory") ?? []
    }
}

