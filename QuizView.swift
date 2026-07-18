import SwiftUI

// MARK: - Quiz View

struct QuizView: View {
    @EnvironmentObject var store: StudyStore
    let language: String

    @State private var selectedCategory: String? = nil
    @State private var questions: [QuizQuestion] = []
    @State private var currentIndex = 0
    @State private var selectedAnswer: String? = nil
    @State private var correctCount = 0
    @State private var isFinished = false
    @State private var comfortStars: Int = 0
    @State private var comfortSubmitted: Bool = false
    @State private var customCategories: [CustomCategory] = []
    
    var allCategories: [String] {
        let customs = customCategories.map { $0.name }
        return PresetCards.allCategories + customs
    }

    struct QuizQuestion: Identifiable {
        let id = UUID()
        let card: Flashcard
        let options: [String]
        let correct: String
    }

    var body: some View {
        ScrollView(showsIndicators: true) {
            VStack(spacing: 20) {
                if let category = selectedCategory {
                    if isFinished {
                        quizResultView(category: category)
                    } else if !questions.isEmpty {
                        quizQuestionView(category: category)
                    }
                } else {
                    categoryPicker
                }
            }
            .onAppear { customCategories = CustomCategoryStore.load() }
            .padding(.top, 16)
            .padding(.bottom, 30)
        }
    }

    // MARK: Category picker
    var categoryPicker: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Quiz yourself on a category")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                .padding(.horizontal, 24)

            ForEach(allCategories, id: \.self) { category in
                let cards = store.cards(for: language, category: category)
                let scores = store.categoryScores(for: language)
                let lastScore = scores[category]

                Button {
                    startQuiz(category: category, cards: cards)
                } label: {
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(categoryColor(for: category).opacity(0.15))
                                .frame(width: 48, height: 48)
                            Image(systemName: categoryIcon(for: category))
                                .font(.system(size: 20))
                                .foregroundColor(categoryColor(for: category))
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Text(category)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.black)
                            Text("\(cards.count) cards available")
                                .font(.system(size: 12))
                                .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                        }

                        Spacer()

                        if let score = lastScore {
                            VStack(spacing: 2) {
                                Text("\(Int(score))%")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(score >= 70 ? .green : score >= 40 ? .orange : .red)
                                Text("last")
                                    .font(.system(size: 10))
                                    .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                            }
                        } else {
                            Text("New")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.blue)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Color.blue.opacity(0.1))
                                .cornerRadius(8)
                        }

                        Image(systemName: "chevron.right")
                            .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                            .font(.system(size: 12))
                    }
                    .padding(16)
                    .background(Color.white)
                    .cornerRadius(14)
                    .shadow(color: .black.opacity(0.06), radius: 5, y: 2)
                }
                .buttonStyle(.plain)
                .disabled(cards.count < 4)
                .padding(.horizontal, 24)
            }
        }
    }

    // MARK: Quiz question
    func quizQuestionView(category: String) -> some View {
        let q = questions[currentIndex]

        return VStack(spacing: 20) {
            HStack {
                Button { selectedCategory = nil } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(.gray)
                }
                Spacer()
                Text("\(currentIndex + 1) / \(questions.count)")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
            }
            .padding(.horizontal, 24)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4).fill(Color.gray.opacity(0.2)).frame(height: 6)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(categoryColor(for: category))
                        .frame(width: geo.size.width * CGFloat(currentIndex) / CGFloat(questions.count), height: 6)
                }
            }
            .frame(height: 6)
            .padding(.horizontal, 24)

            Text(category)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(categoryColor(for: category))
                .cornerRadius(20)

            VStack(spacing: 8) {
                Text("What does this mean?")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                    .textCase(.uppercase)

                Text(q.card.term)
                    .font(.system(size: 34, weight: .heavy))
                    .foregroundColor(.black)
                    .multilineTextAlignment(.center)

                if let pron = q.card.pronunciation {
                    Text("/ \(pron) /")
                        .font(.system(size: 15))
                        .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                        .italic()
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity)
            .background(Color.white)
            .cornerRadius(18)
            .shadow(color: .black.opacity(0.07), radius: 8, y: 3)
            .padding(.horizontal, 24)

            VStack(spacing: 10) {
                ForEach(q.options, id: \.self) { option in
                    quizOptionButton(option: option, correct: q.correct)
                }
            }
            .padding(.horizontal, 24)

            if selectedAnswer != nil {
                Button {
                    if currentIndex < questions.count - 1 {
                        currentIndex += 1
                        selectedAnswer = nil
                    } else {
                        isFinished = true
                        let result = QuizResult(
                            language: language,
                            category: category,
                            correct: correctCount,
                            total: questions.count
                        )
                        store.saveQuizResult(result)
                    }
                } label: {
                    Text(currentIndex < questions.count - 1 ? "Next Question →" : "See Results")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.blue)
                        .cornerRadius(14)
                }
                .padding(.horizontal, 24)
            }
        }
    }

    @ViewBuilder
    func quizOptionButton(option: String, correct: String) -> some View {
        let isSelected = selectedAnswer == option
        let isCorrect = option == correct
        let revealed = selectedAnswer != nil

        Button {
            guard selectedAnswer == nil else { return }
            selectedAnswer = option
            if option == correct { correctCount += 1 }
        } label: {
            HStack {
                Text(option)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(revealed ? (isCorrect ? .white : isSelected ? .white : .black) : .black)
                    .multilineTextAlignment(.leading)
                Spacer()
                if revealed && isCorrect {
                    Image(systemName: "checkmark.circle.fill").foregroundColor(.white)
                } else if revealed && isSelected && !isCorrect {
                    Image(systemName: "xmark.circle.fill").foregroundColor(.white)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(revealed ? (isCorrect ? Color.green : isSelected ? Color.red : Color.white) : Color.white)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(
                        revealed ? (isCorrect ? Color.green : isSelected ? Color.red : Color.gray.opacity(0.15)) : Color.gray.opacity(0.15),
                        lineWidth: 1.5
                    )
            )
            .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
        }
        .buttonStyle(.plain)
        .disabled(selectedAnswer != nil)
    }

    // MARK: Result
    func quizResultView(category: String) -> some View {
        let pct = questions.isEmpty ? 0 : Int(Double(correctCount) / Double(questions.count) * 100)

        return VStack(spacing: 24) {
            Spacer()

            ZStack {
                Circle().stroke(Color.gray.opacity(0.15), lineWidth: 12).frame(width: 140, height: 140)
                Circle()
                    .trim(from: 0, to: CGFloat(pct) / 100)
                    .stroke(pct >= 70 ? Color.green : pct >= 40 ? Color.orange : Color.red,
                            style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .frame(width: 140, height: 140)
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 2) {
                    Text("\(pct)%")
                        .font(.system(size: 32, weight: .heavy))
                        .foregroundStyle(Color.black)
                    Text("\(correctCount)/\(questions.count) correct")
                        .font(.system(size: 12))
                        .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                }
            }

            Text(pct >= 70 ? "Excellent! 🎉" : pct >= 40 ? "Good effort!" : "Keep studying!")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Color.black)

            Text("\(category)  ★  \(language)")
            .font(.subheadline).foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
            
            VStack(spacing: 12) {
                Text("How Comfortable are you with this category?")
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(.green)
                    .frame(width: 340, alignment: .leading)
                
                Text("1 star - I have no clue")
                    .fontWeight(.medium)
                    .foregroundStyle(Color.black)
                    .frame(width: 340, alignment: .leading)
                
                Text("5 stars - I'm completely comfortable")
                    .fontWeight(.medium)
                    .foregroundStyle(Color.black)
                    .frame(width: 340, alignment: .leading)
                
                       
                HStack(spacing: 8) {
                    ForEach(1...5, id: \.self) { star in
                        Button {
                            comfortStars = star
                        } label: {
                            Image(star <= comfortStars ? "colored-star" : "uncolored-star")
                                .resizable()
                                .frame(width: 40, height: 40)
                            
                        }
                    }
                }
                .padding(16)
                .background(Color(red: 0.93, green: 0.86, blue: 0.81))
                .cornerRadius(13)
                    .frame(width: 340)
            }
            
            if comfortStars > 0 && !comfortSubmitted {
                Button {
                    comfortSubmitted = true
                    store.saveDataEntry(
                        language: language,
                        category: category,
                        quizScore: Double(pct),
                        comfortStars: comfortStars
                    )
                } label : {
                    Text("Save")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.green)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 10)
                        .underline()
                }
            }

            VStack(spacing: 12) {
                Button {
                    startQuiz(
                        category: selectedCategory ?? category,
                        cards: store.cards(for: language, category: selectedCategory ?? category)
                    )
                } label: {
                    Text("Retry")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.blue)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(14)
                }

                Button {
                    selectedCategory = nil
                } label: {
                    Text("Back to Categories")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.blue)
                        .cornerRadius(14)
                }
            }
            .padding(.horizontal, 24)

            Spacer()
        }
    }

    // MARK: Build questions
    func startQuiz(category: String, cards: [Flashcard]) {
        guard cards.count >= 4 else { return }

        let shuffled = cards.shuffled()
        var built: [QuizQuestion] = []

        for card in shuffled.prefix(max(5, shuffled.count)) {
            let wrongs = shuffled
                .filter { $0.id != card.id }
                .shuffled()
                .prefix(3)
                .map { $0.definition }

            let options = ([card.definition] + wrongs).shuffled()

            built.append(QuizQuestion(card: card, options: options, correct: card.definition))
        }

        questions = built
        currentIndex = 0
        correctCount = 0
        selectedAnswer = nil
        isFinished = false
        selectedCategory = category
    }

    func categoryIcon(for category: String) -> String {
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
}
