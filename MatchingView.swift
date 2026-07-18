import SwiftUI

// MARK: - Memory Card Model

struct MemoryCard: Identifiable {
    let id = UUID()
    let text: String
    let pairID: UUID
    let isTerm: Bool
    var isFaceUp = false
    var isMatched = false
}

// MARK: - Matching View

struct MatchingView: View {
    @EnvironmentObject var store: StudyStore
    let language: String

    @State private var selectedCategory: String? = nil
    @State private var cards: [MemoryCard] = []
    @State private var firstFlipped: MemoryCard? = nil
    @State private var secondFlipped: MemoryCard? = nil
    @State private var isChecking = false
    @State private var matchCount = 0
    @State private var moves = 0
    @State private var isFinished = false
    @State private var timeElapsed = 0
    @State private var gameTimer: Timer? = nil
    @State private var showResult = false
    @State private var customCategories: [CustomCategory] = []
    
    var allCategories: [String] {
        let customs = customCategories
            .map { $0.name }
            .filter { store.cards(for: language, category: $0).count >= 2 }
        return PresetCards.allCategories + customs
    }

    let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    var totalPairs: Int { cards.count / 2 }
    
    func loadCustomCategories() {
        customCategories = CustomCategoryStore.load()
    }

    var body: some View {
        ScrollView(showsIndicators: true) {
            VStack(spacing: 20) {
                if let category = selectedCategory {
                    if showResult {
                        resultView(category: category)
                    } else {
                        gameView(category: category)
                    }
                } else {
                    categoryPicker
                }
            }
            .padding(.top, 16)
            .padding(.bottom, 30)
        }
        .onAppear { customCategories = CustomCategoryStore.load() }
    }

    // MARK: Category picker
    var categoryPicker: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Choose a category")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                .padding(.horizontal, 24)

            ForEach(allCategories, id: \.self) { category in
                let count = store.cards(for: language, category: category).count

                Button {
                    startGame(category: category)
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
                            Text("\(min(count, 6)) pairs")
                                .font(.system(size: 12))
                                .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                        }

                        Spacer()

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
                .disabled(count < 2)
                .padding(.horizontal, 24)
            }
        }
    }

    // MARK: Game view
    func gameView(category: String) -> some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                Button {
                    stopTimer()
                    selectedCategory = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(.gray)
                }

                Spacer()

                Text(category)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(categoryColor(for: category))
                    .cornerRadius(20)

                Spacer()

                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.system(size: 12))
                        .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                    Text(timeString)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
                        .monospacedDigit()
                }
            }
            .padding(.horizontal, 24)

            // Stats row
            HStack(spacing: 16) {
                statBadge(label: "Matches", value: "\(matchCount)/\(totalPairs)", color: .green)
                statBadge(label: "Moves", value: "\(moves)", color: .blue)
            }
            .padding(.horizontal, 24)

            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.gray.opacity(0.2))
                        .frame(height: 6)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(categoryColor(for: category))
                        .frame(
                            width: totalPairs > 0
                                ? geo.size.width * CGFloat(matchCount) / CGFloat(totalPairs)
                                : 0,
                            height: 6
                        )
                        .animation(.easeInOut, value: matchCount)
                }
            }
            .frame(height: 6)
            .padding(.horizontal, 24)

            // Card grid
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(cards.indices, id: \.self) { index in
                    MemoryCardView(card: cards[index], color: categoryColor(for: category))
                        .onTapGesture { flipCard(at: index) }
                }
            }
            .padding(.horizontal, 24)
        }
    }

    func statBadge(label: String, value: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: 20, weight: .heavy)).foregroundColor(color)
            Text(label).font(.system(size: 11))
                .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
    }

    // MARK: Result view
    func resultView(category: String) -> some View {
        VStack(spacing: 24) {
            Spacer()

            Text("🎉")
                .font(.system(size: 64))

            Text("All matched!")
                .font(.system(size: 28, weight: .heavy))
                .foregroundColor(.black)

            VStack(spacing: 16) {
                resultStat(icon: "clock.fill",    label: "Time",  value: timeString,    color: .blue)
                resultStat(icon: "hand.tap.fill", label: "Moves", value: "\(moves)",    color: .blue)
                resultStat(icon: "star.fill",     label: "Pairs", value: "\(matchCount)", color: .blue)
            }
            .padding(20)
            .background(Color.white)
            .foregroundColor(.black)
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.06), radius: 8, y: 2)
            .padding(.horizontal, 40)

            Text(moves <= totalPairs + 2 ? "Perfect memory! Woah." : moves <= totalPairs * 2 ? "Nice! Nice!" : "Keep practicing!")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))

            VStack(spacing: 12) {
                Button {
                    startGame(category: category)
                } label: {
                    Text("Play Again")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.blue)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(14)
                }

                Button {
                    showResult = false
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
            .padding(.horizontal, 40)

            Spacer()
        }
    }

    func resultStat(icon: String, label: String, value: String, color: Color) -> some View {
        HStack {
            Image(systemName: icon).foregroundColor(color).frame(width: 24)
            Text(label).font(.system(size: 15)).foregroundColor(Color(red: 0.37, green: 0.37, blue: 0.37))
            Spacer()
            Text(value).font(.system(size: 15, weight: .bold)).monospacedDigit()
        }
    }

    // MARK: - Game Logic

    func startGame(category: String) {
        let sourceCards = store.cards(for: language, category: category)
            .shuffled()
            .prefix(6)

        var memoryCards: [MemoryCard] = []
        for card in sourceCards {
            let pairID = UUID()
            memoryCards.append(MemoryCard(text: card.term,       pairID: pairID, isTerm: true))
            memoryCards.append(MemoryCard(text: card.definition, pairID: pairID, isTerm: false))
        }

        cards = memoryCards.shuffled()
        firstFlipped = nil
        secondFlipped = nil
        matchCount = 0
        moves = 0
        isFinished = false
        showResult = false
        selectedCategory = category
        timeElapsed = 0
        startTimer()
    }

    func flipCard(at index: Int) {
        guard !isChecking else { return }
        guard !cards[index].isFaceUp else { return }
        guard !cards[index].isMatched else { return }

        cards[index].isFaceUp = true

        if firstFlipped == nil {
            firstFlipped = cards[index]
        } else if secondFlipped == nil {
            secondFlipped = cards[index]
            moves += 1
            checkForMatch()
        }
    }

    func checkForMatch() {
        guard let first = firstFlipped, let second = secondFlipped else { return }
        isChecking = true

        if first.pairID == second.pairID {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                for i in cards.indices {
                    if cards[i].pairID == first.pairID {
                        cards[i].isMatched = true
                    }
                }
                matchCount += 1
                firstFlipped = nil
                secondFlipped = nil
                isChecking = false

                if matchCount == totalPairs {
                    stopTimer()
                    
                    if let category = selectedCategory {
                        let result = MatchingResult(
                            language: language,
                            category: category,
                            timeSeconds: timeElapsed
                        )
                        store.saveMatchResult(result)
                    }
                    withAnimation(.easeInOut(duration: 0.4)) {
                        showResult = true
                    }
                }
            }
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                for i in cards.indices {
                    if cards[i].id == first.id || cards[i].id == second.id {
                        cards[i].isFaceUp = false
                    }
                }
                firstFlipped = nil
                secondFlipped = nil
                isChecking = false
            }
        }
    }

    var timeString: String {
        let minutes = timeElapsed / 60
        let seconds = timeElapsed % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    func startTimer() {
        stopTimer()
        gameTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            DispatchQueue.main.async {
                timeElapsed += 1
            }
        }
    }

    func stopTimer() {
        gameTimer?.invalidate()
        gameTimer = nil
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

// MARK: - Memory Card View

struct MemoryCardView: View {
    let card: MemoryCard
    let color: Color

    var body: some View {
        ZStack {
            // Back
            RoundedRectangle(cornerRadius: 10)
                .fill(LinearGradient(colors: [color, color.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .opacity(card.isFaceUp ? 0 : 1)

            Image(systemName: "questionmark.app.fill")
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(.white.opacity(0.5))
                .opacity(card.isFaceUp ? 0 : 1)

            // Front
            RoundedRectangle(cornerRadius: 10)
                .fill(card.isMatched ? Color.green.opacity(0.15) : Color.white)
                .opacity(card.isFaceUp ? 1 : 0)

            RoundedRectangle(cornerRadius: 10)
                .stroke(card.isMatched ? Color.green : color.opacity(0.3), lineWidth: 1.5)
                .opacity(card.isFaceUp ? 1 : 0)

            Text(card.text)
                .font(.system(size: 12, weight: card.isTerm ? .bold : .regular))
                .foregroundColor(card.isMatched ? .green : .black)
                .multilineTextAlignment(.center)
                .padding(6)
                .opacity(card.isFaceUp ? 1 : 0)
        }
        .frame(height: 80)
        .rotation3DEffect(
            .degrees(card.isFaceUp ? 0 : 180),
            axis: (x: 0, y: 1, z: 0),
            perspective: 0.5
        )
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: card.isFaceUp)
        .animation(.easeInOut(duration: 0.3), value: card.isMatched)
        .opacity(card.isMatched ? 0.6 : 1.0)
    }
}
