import SwiftUI
import Charts

// MARK: - Custom Category Model

struct CustomCategory: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var colorHex: String  // stored as hex string e.g. "#FF6B6B"

    init(name: String, colorHex: String) {
        self.id = UUID()
        self.name = name
        self.colorHex = colorHex
    }

    var color: Color {
        Color(hex: colorHex) ?? .blue
    }
}

// MARK: - Color hex extension

extension Color {
    init?(hex: String) {
        var h = hex.trimmingCharacters(in: .whitespaces).uppercased()
        if h.hasPrefix("#") { h.removeFirst() }
        guard h.count == 6, let rgb = UInt64(h, radix: 16) else { return nil }
        self.init(
            red:   Double((rgb >> 16) & 0xFF) / 255,
            green: Double((rgb >> 8)  & 0xFF) / 255,
            blue:  Double( rgb        & 0xFF) / 255
        )
    }

    func toHex() -> String {
        let ui = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
    }
}

// MARK: - Custom Category Store (simple singleton-style UserDefaults helper)

class CustomCategoryStore {
    static let key = "customCategories"

    static func load() -> [CustomCategory] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let cats = try? JSONDecoder().decode([CustomCategory].self, from: data) else { return [] }
        return cats
    }

    static func save(_ cats: [CustomCategory]) {
        if let encoded = try? JSONEncoder().encode(cats) {
            UserDefaults.standard.set(encoded, forKey: key)
        }
    }
}

// MARK: - Category color helper (preset + custom)

func categoryColor(for category: String) -> Color {
    switch category {
    case "Greetings & Farewells":  return Color(red: 0.34, green: 0.68, blue: 0.34)
    case "Food & Eating":          return Color(red: 0.95, green: 0.55, blue: 0.20)
    case "Shopping":               return Color(red: 0.39, green: 0.67, blue: 0.83)
    case "Emergency & Health":     return Color(red: 0.85, green: 0.30, blue: 0.30)
    case "Home & Family":          return Color(red: 0.60, green: 0.40, blue: 0.80)
    case "Feelings & Emotions":    return Color(red: 0.92, green: 0.70, blue: 0.20)
    case "Travel & Transportation": return Color(red: 0.50, green: 0.80, blue: 0.20)
    case "School & Work":          return Color(red: 0.75, green: 0.25, blue: 0.85)
    default:
        // Check custom categories
        let custom = CustomCategoryStore.load()
        if let match = custom.first(where: { $0.name == category }) {
            return match.color
        }
        return .blue
    }
}

// MARK: - Language Badge

struct LanguageBadgeView: View {
    let language: String
    let size: CGFloat
    var onDelete: (() -> Void)? = nil
    @State private var showDeleteConfirm = false

    var assetName: String? {
        switch language.lowercased() {
        case "haitian creole":               return "Creolebadge"
        case "french":                       return "Frenchbadge"
        case "spanish":                      return "Spanishbadge"
        case "vietnamese":                   return "Vietnamesebadge"
        case "mandarin", "mandarin chinese": return "Mandarinbadge"
        case "japanese":                     return "Japanesebadge"
        case "korean":                       return "Koreanbadge"
        case "arabic":                       return "Arabicbadge"
        case "tagalog":                      return "Tagalogbadge"
        case "english":                      return "Englishbadge"
        default:                             return nil
        }
    }

    var body: some View {
        VStack(spacing: 6) {
            if let name = assetName, UIImage(named: name) != nil {
                Image(name)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.blue, lineWidth: 2))
                    .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
            } else {
                ZStack {
                    Circle()
                        .fill(Color.blue.opacity(0.13))
                        .frame(width: size, height: size)
                    Image("Languagebadge")
                        .resizable()
                        .scaledToFit()
                        .frame(width: size * 0.48)
                        .foregroundColor(.blue)
                }
                .overlay(Circle().stroke(Color.blue, lineWidth: 2))
                .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
            }

            Text(language)
                .font(.system(size: size * 0.19, weight: .semibold))
                .foregroundColor(.black)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .frame(width: size + 10)
        }
        .onLongPressGesture { showDeleteConfirm = true }
        .confirmationDialog("Remove \(language)?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { onDelete?() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will remove \(language) from your learning stack.")
        }
    }
}

// MARK: - Add Language Modal

struct AddLanguageModal: View {
    @Environment(\.dismiss) var dismiss
    @Binding var learningLanguages: [String]

    let presetLanguages = [
        "Haitian Creole", "French", "Spanish", "Vietnamese",
        "Mandarin", "Japanese", "Korean", "Arabic", "Tagalog", "English"
    ]

    @State private var customLanguage = ""

    var availablePresets: [String] {
        presetLanguages.filter { !learningLanguages.contains($0) }
    }

    func add(_ language: String) {
        let trimmed = language.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !learningLanguages.contains(trimmed) else { return }
        learningLanguages.append(trimmed)
        saveProfile()
        dismiss()
    }

    func saveProfile() {
        if let data = UserDefaults.standard.data(forKey: "userProfile"),
           var profile = try? JSONDecoder().decode(UserProfile.self, from: data) {
            profile = UserProfile(
                name: profile.name,
                primaryLanguage: profile.primaryLanguage,
                learningLanguages: learningLanguages,
                ratings: profile.ratings
            )
            if let encoded = try? JSONEncoder().encode(profile) {
                UserDefaults.standard.set(encoded, forKey: "userProfile")
            }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.97, green: 0.92, blue: 0.86).ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        if !availablePresets.isEmpty {
                            Text("Preset Languages")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(Color(red: 0.40, green: 0.40, blue: 0.40))
                                .padding(.horizontal, 24)
                                .padding(.top, 8)

                            VStack(spacing: 0) {
                                ForEach(availablePresets, id: \.self) { language in
                                    Button { add(language) } label: {
                                        HStack {
                                            LanguageBadgeView(language: language, size: 40)
                                            Text(language)
                                                .font(.system(size: 16, weight: .medium))
                                                .foregroundColor(.black)
                                            Spacer()
                                            Image(systemName: "plus.circle").foregroundColor(.blue)
                                        }
                                        .padding(.horizontal, 20)
                                        .padding(.vertical, 12)
                                        .background(Color.white)
                                    }
                                    Divider().padding(.leading, 80)
                                }
                            }
                            .cornerRadius(14)
                            .padding(.horizontal, 24)
                        }

                        Text("Don't see your language?")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color(red: 0.40, green: 0.40, blue: 0.40))
                            .padding(.horizontal, 24)

                        VStack(spacing: 12) {
                            TextField(text: $customLanguage, prompt: Text("e.g. Turkish, Swahili, Punjabi...").foregroundStyle(Color.black)) { }
                                .padding(14)
                                .background(Color.white)
                                .cornerRadius(12)
                                .font(.system(size: 15))
                                .foregroundStyle(Color(red: 0.36, green: 0.36, blue: 0.36))

                            Button { add(customLanguage) } label: {
                                Text("Add Language")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(customLanguage.trimmingCharacters(in: .whitespaces).isEmpty ? Color.gray : Color.blue)
                                    .cornerRadius(12)
                            }
                            .disabled(customLanguage.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                        .padding(.horizontal, 24)
                    }
                    .padding(.bottom, 30)
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.light, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Add Language")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundColor(.black)
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Category Card View

struct CategoryCardView: View {
    let card: Flashcard
    let categoryColor: Color
    let width: CGFloat
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                Text(card.category)
                    .font(.system(size: width * 0.072, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(categoryColor)
                    .cornerRadius(7)
                    .lineLimit(1)

                Spacer()

                Text(card.term)
                    .font(.system(size: width * 0.11, weight: .bold))
                    .foregroundColor(.black)
                    .lineLimit(2)

                Text(card.definition)
                    .font(.system(size: width * 0.088))
                    .foregroundColor(Color(red: 0.40, green: 0.40, blue: 0.40))
                    .lineLimit(2)

                Spacer()

                HStack {
                    Spacer()
                    Text("Study →")
                        .font(.system(size: width * 0.075, weight: .medium))
                        .foregroundColor(categoryColor)
                }
            }
            .padding(12)
            .frame(width: width, height: width * 0.92)
            .background(Color.white)
            .cornerRadius(14)
            .shadow(color: .black.opacity(0.07), radius: 6, y: 2)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Add Custom Card Button

struct AddCustomCardButton: View {
    let width: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: width * 0.24))
                    .foregroundColor(.blue)
                Text("Add Custom\nCard")
                    .font(.system(size: width * 0.09, weight: .medium))
                    .foregroundColor(.blue)
                    .multilineTextAlignment(.center)
            }
            .frame(width: width, height: width * 0.92)
            .background(Color.blue.opacity(0.07))
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.blue.opacity(0.25), lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Add Custom Card Modal

struct AddCustomCardModal: View {
    @Environment(\.dismiss) var dismiss
    let language: String
    let onSave: (Flashcard) -> Void

    // Card fields
    @State private var term = ""
    @State private var definition = ""
    @State private var pronunciation = ""
    @State private var culturalNote = ""
    @State private var dialectNote = ""

    // Category selection
    @State private var selectedCategory = ""
    @State private var customCategories: [CustomCategory] = []

    // Add new category sheet
    @State private var showAddCategory = false

    let presetCategories = PresetCards.allCategories

    var allCategories: [String] {
        presetCategories + customCategories.map { $0.name }
    }

    var canSave: Bool {
        !term.trimmingCharacters(in: .whitespaces).isEmpty &&
        !definition.trimmingCharacters(in: .whitespaces).isEmpty &&
        !selectedCategory.isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.97, green: 0.92, blue: 0.86).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {

                        // MARK: Card Fields
                        VStack(alignment: .leading, spacing: 16) {
                            fieldLabel("Term (\(language))")
                            TextField(text: $term, prompt: Text("e.g. Bonjour").foregroundStyle(Color.black)) { }
                            .textFieldStyle(RoundedTextFieldStyle())
                            .foregroundStyle(Color.black)

                            fieldLabel("Pronunciation (optional)")
                            TextField(text: $pronunciation, prompt: Text("e.g. bohn-ZHOO").foregroundStyle(Color.black)) { }
                                .textFieldStyle(RoundedTextFieldStyle())
                                .foregroundStyle(Color.black)

                            fieldLabel("Definition (English)")
                            TextField(text: $definition, prompt: Text("e.g. Hello").foregroundStyle(Color.black)) { }
                                .textFieldStyle(RoundedTextFieldStyle())
                                .foregroundStyle(Color.black)

                            fieldLabel("Cultural Note (optional)")
                            TextField(text: $culturalNote, prompt: Text("e.g. Used informally in Haiti...").foregroundStyle(Color.black), axis: .vertical) { }
                                .lineLimit(3, reservesSpace: true)
                                .textFieldStyle(RoundedTextFieldStyle())
                                .foregroundStyle(Color.black)

                            fieldLabel("Regional/Dialect Note (optional)")
                            TextField(text: $dialectNote, prompt: Text("e.g. In northern regions...").foregroundStyle(Color.black), axis: .vertical) { }
                                .lineLimit(3, reservesSpace: true)
                                .textFieldStyle(RoundedTextFieldStyle())
                                .foregroundStyle(Color.black)

                        }
                        .padding(.horizontal, 24)

                        // MARK: Category Picker
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Category")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(Color(red: 0.40, green: 0.40, blue: 0.40))
                                Spacer()
                                Button {
                                    showAddCategory = true
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "plus.circle.fill")
                                        Text("New Category")
                                    }
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(.blue)
                                }
                            }
                            .padding(.horizontal, 24)

                            // Scrollable category chips
                            ScrollView(.horizontal, showsIndicators: true) {
                                HStack(spacing: 10) {
                                    ForEach(allCategories, id: \.self) { category in
                                        Button {
                                            selectedCategory = category
                                        } label: {
                                            HStack(spacing: 6) {
                                                Circle()
                                                    .fill(categoryColor(for: category))
                                                    .frame(width: 10, height: 10)
                                                Text(category)
                                                    .font(.system(size: 13, weight: .semibold))
                                            }
                                            .foregroundColor(selectedCategory == category ? .white : .black)
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 9)
                                            .background(
                                                selectedCategory == category
                                                ? categoryColor(for: category)
                                                : Color.white
                                            )
                                            .cornerRadius(20)
                                            .shadow(color: .black.opacity(0.05), radius: 3, y: 1)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.horizontal, 24)
                                .padding(.vertical, 4)
                            }

                            if selectedCategory.isEmpty {
                                Text("Please select a category")
                                    .font(.system(size: 12))
                                    .foregroundColor(.orange)
                                    .padding(.horizontal, 24)
                            }
                        }

                        // MARK: Save Button
                        Button {
                            let card = Flashcard(
                                term: term.trimmingCharacters(in: .whitespaces),
                                pronunciation: pronunciation.trimmingCharacters(in: .whitespaces).isEmpty ? nil : pronunciation.trimmingCharacters(in: .whitespaces),
                                definition: definition.trimmingCharacters(in: .whitespaces),
                                category: selectedCategory,
                                language: language,
                                isCustom: true,
                                culturalNote: culturalNote.trimmingCharacters(in: .whitespaces).isEmpty ? nil : culturalNote.trimmingCharacters(in: .whitespaces),
                                dialectNote: dialectNote.trimmingCharacters(in: .whitespaces).isEmpty ? nil : dialectNote.trimmingCharacters(in: .whitespaces)
                            )
                            onSave(card)
                            dismiss()
                        } label: {
                            Text("Save Card")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(canSave ? Color.green : Color.gray)
                                .cornerRadius(14)
                        }
                        .disabled(!canSave)
                        .padding(.horizontal, 24)
                        .padding(.bottom, 30)
                    }
                    .padding(.top, 20)
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.light, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("New Card - \(language)")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundColor(.black)
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear { customCategories = CustomCategoryStore.load() }
            .sheet(isPresented: $showAddCategory, onDismiss: {
                customCategories = CustomCategoryStore.load()
            }) {
                AddCategorySheet { newCategory in
                    var cats = CustomCategoryStore.load()
                    cats.append(newCategory)
                    CustomCategoryStore.save(cats)
                    customCategories = cats
                    selectedCategory = newCategory.name
                }
            }
        }
    }

    func fieldLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(Color(red: 0.40, green: 0.40, blue: 0.40))
    }
}

// MARK: - Rounded Text Field Style

struct RoundedTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding(14)
            .background(Color.white)
            .cornerRadius(12)
            .font(.system(size: 15))
    }
}

// MARK: - Add Category Sheet

struct AddCategorySheet: View {
    @Environment(\.dismiss) var dismiss
    let onAdd: (CustomCategory) -> Void

    @State private var name = ""
    @State private var selectedColor: Color = .blue

    let colorOptions: [(name: String, color: Color)] = [
        ("Red",    Color(red: 0.85, green: 0.30, blue: 0.30)),
        ("Orange", Color(red: 0.95, green: 0.55, blue: 0.20)),
        ("Yellow", Color(red: 0.92, green: 0.70, blue: 0.20)),
        ("Green",  Color(red: 0.34, green: 0.68, blue: 0.34)),
        ("Teal",   Color(red: 0.20, green: 0.70, blue: 0.65)),
        ("Blue",   Color(red: 0.39, green: 0.67, blue: 0.83)),
        ("Indigo", Color(red: 0.35, green: 0.35, blue: 0.85)),
        ("Purple", Color(red: 0.60, green: 0.40, blue: 0.80)),
        ("Pink",   Color(red: 0.90, green: 0.40, blue: 0.60)),
        ("Brown",  Color(red: 0.60, green: 0.40, blue: 0.25)),
    ]

    var canAdd: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.97, green: 0.92, blue: 0.86).ignoresSafeArea()

                VStack(spacing: 24) {

                    // Preview badge
                    Text(name.isEmpty ? "Category Name" : name)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(selectedColor)
                        .cornerRadius(20)
                        .padding(.top, 8)

                    // Name field
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Category Name")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color(red: 0.40, green: 0.40, blue: 0.40))
                        TextField(text: $name, prompt: Text("e.g. Travel, Business, Slang...").foregroundStyle(Color.black)) { }
                            .padding(14)
                            .background(Color.white)
                            .cornerRadius(12)
                            .font(.system(size: 15))
                            .foregroundStyle(Color.black)
                    }
                    .padding(.horizontal, 24)

                    // Color picker
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Choose a Color")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color(red: 0.40, green: 0.40, blue: 0.40))
                            .padding(.horizontal, 24)

                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 14) {
                            ForEach(colorOptions, id: \.name) { option in
                                Button {
                                    selectedColor = option.color
                                } label: {
                                    ZStack {
                                        Circle()
                                            .fill(option.color)
                                            .frame(width: 44, height: 44)
                                        if selectedColor == option.color {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 16, weight: .bold))
                                                .foregroundColor(.white)
                                        }
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 24)
                    }

                    // Add button
                    Button {
                        let hex = selectedColor.toHex()
                        let category = CustomCategory(
                            name: name.trimmingCharacters(in: .whitespaces),
                            colorHex: hex
                        )
                        onAdd(category)
                        dismiss()
                    } label: {
                        Text("Add Category")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(canAdd ? selectedColor : Color.gray)
                            .cornerRadius(14)
                    }
                    .disabled(!canAdd)
                    .padding(.horizontal, 24)

                    Spacer()
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.light, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("New Category")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundColor(.black)
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Flip Card Review View

struct FlipCardReviewView: View {
    let cards: [Flashcard]
    let language: String
    let category: String
    
    @State private var displayCards: [Flashcard] = []
    @State private var currentIndex = 0
    @State private var isFlipped = false
    @State private var rotation = 0.0
    @State private var showInfo = false
    @State private var primaryLanguage: String? = nil
    
    var current: Flashcard? { displayCards.isEmpty ? nil : displayCards[currentIndex] }

    
    var nativeTranslation: Flashcard? {
        guard language == "English",
              let lang = primaryLanguage,
              lang != "English",
              let card = current
        else { return nil }
        return PresetCards.nativeMatch(forEnglishTerm: card.term, in: lang)
    }

    func flip() {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            rotation += 180
            isFlipped.toggle()
        }
    }

    func goTo(index: Int) {
        isFlipped = false
        rotation = 0
        withAnimation(.easeInOut(duration: 0.2)) {
            currentIndex = index
        }
    }
    
    func shuffle() {
        withAnimation(.easeInOut(duration: 0.15)) {
            isFlipped = false
            rotation = 0
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            displayCards = displayCards.shuffled()
            currentIndex = 0
        }
    }

    var body: some View {
        ZStack {
            Color(red: 0.97, green: 0.92, blue: 0.86)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Text(category)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(categoryColor(for: category))
                    .cornerRadius(20)

                Text("\(currentIndex + 1) of \(displayCards.count)")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color(red: 0.40, green: 0.40, blue: 0.40))

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4).fill(Color.gray.opacity(0.2)).frame(height: 6)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(categoryColor(for: category))
                            .frame(width: geo.size.width * CGFloat(currentIndex + 1) / CGFloat(max(1, displayCards.count)), height: 6)
                            .animation(.easeInOut, value: currentIndex)
                    }
                }
                .frame(height: 6)
                .padding(.horizontal, 24)

                ZStack {
                    cardFace(isFront: true)
                        .opacity(isFlipped ? 0 : 1)
                        .rotation3DEffect(.degrees(rotation), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
                    cardFace(isFront: false)
                        .opacity(isFlipped ? 1 : 0)
                        .rotation3DEffect(.degrees(rotation - 180), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
                }
                .frame(maxWidth: 500)
                .padding(.horizontal, 24)
                .onTapGesture { flip() }

                Text("Tap card to flip")
                    .font(.caption)
                    .foregroundColor(Color(red: 0.40, green: 0.40, blue: 0.40))
                    .underline()

                HStack(spacing: 40) {
                    Button { goTo(index: currentIndex - 1) } label: {
                        Image(systemName: "chevron.left.circle.fill")
                            .font(.system(size: 44))
                            .foregroundColor(currentIndex > 0 ? categoryColor(for: category) : .gray.opacity(0.3))
                    }
                    .disabled(currentIndex == 0)

                    Button { goTo(index: currentIndex + 1) } label: {
                        Image(systemName: "chevron.right.circle.fill")
                            .font(.system(size: 44))
                            .foregroundColor(currentIndex < displayCards.count - 1 ? categoryColor(for: category) : .gray.opacity(0.3))
                    }
                    .disabled(currentIndex == displayCards.count - 1)
                }
                
                Button {
                    shuffle()
                } label: {
                    VStack {
                        Image(systemName: "shuffle")
                            .font(.system(size: 40))
                            .foregroundColor(categoryColor(for: category))
                        Text("Shuffle Cards")
                            .font(.footnote)
                            .underline()
                            .foregroundColor(Color(red: 0.33, green: 0.33, blue: 0.33))
                    }
                }
                .onAppear {
                    displayCards = cards
                }
                
                Spacer()
            }
            .padding(.top, 20)
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.light, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("\(language) ★ \(category)")
                    .font(.system(size: 19, weight: .bold))
                    .foregroundColor(.black)
            }
        }
        .sheet(isPresented: $showInfo) {
            if let current {
                FlashcardInfoSheet(card: current)
            }
        }
        .onAppear {
            if let data = UserDefaults.standard.data(forKey: "userProfile"),
               let profile = try? JSONDecoder().decode(UserProfile.self, from: data) {
                let lang = profile.primaryLanguage
                if PresetCards.allLanguages.contains(lang) && lang != "English" {
                    primaryLanguage = lang
                }
            }
        }
    }

    @ViewBuilder
    func cardFace(isFront: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(isFront ? Color.white : categoryColor(for: category).opacity(0.08))
                .shadow(color: .black.opacity(0.1), radius: 12, y: 4)

            VStack(spacing: 16) {
                if isFront {
                    Text(category)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12).padding(.vertical, 5)
                        .background(categoryColor(for: category))
                        .cornerRadius(20)
                    Spacer()
                    if let current {
                        Text(current.term)
                            .font(.system(size: 32, weight: .heavy))
                            .foregroundColor(.black)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    if let current {
                        if let p = current.pronunciation {
                            Text("/ \(p) /")
                                .font(.system(size: 16))
                                .foregroundColor(Color(red: 0.40, green: 0.40, blue: 0.40))
                                .italic()
                        }
                    }
                    Spacer()
                    Text("Tap to see definition →")
                        .font(.footnote)
                        .foregroundColor(Color(red: 0.40, green: 0.40, blue: 0.40))
                } else {
                    Spacer()
                    if let current {
                        Text(current.definition)
                            .font(.system(size: 26, weight: .bold))
                            .foregroundColor(.black)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    if let current {
                        if let p = current.englishPronunciation {
                            Text("/ \(p) /")
                                .font(.system(size: 15))
                                .foregroundColor(Color(red: 0.40, green: 0.40, blue: 0.40))
                                .italic()
                        }
                    }
                    Spacer()
                    if let current {
                        if current.culturalNote != nil || current.dialectNote != nil {
                            Button { showInfo = true } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "info.circle.fill")
                                    Text("See cultural notes")
                                        .font(.system(size: 13, weight: .medium))
                                        .underline()
                                }
                                .foregroundColor(categoryColor(for: category))
                                .padding(.horizontal, 16).padding(.vertical, 8)
                                .background(categoryColor(for: category).opacity(0.1))
                                .cornerRadius(20)
                            }
                        }
                    }
                }
            }
            .padding(24)
        }
        .frame(height: 300)
    }
}

// MARK: - Flashcard Info Sheet

struct FlashcardInfoSheet: View {
    let card: Flashcard
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(card.term)
                            .font(.system(size: 28, weight: .heavy))
                            .foregroundColor(.black)
                        if let p = card.pronunciation {
                            Text("/ \(p) /")
                                .font(.system(size: 15))
                                .foregroundColor(Color(red: 0.40, green: 0.40, blue: 0.40))
                                .italic()
                        }
                        Text(card.definition)
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(Color(red: 0.40, green: 0.40, blue: 0.40))
                    }
                    .padding(.horizontal, 24).padding(.top, 8)

                    Divider().padding(.horizontal, 24)

                    if let note = card.culturalNote {
                        noteCard(icon: "apple.meditate", label: "Cultural Note", text: note, color: .green)
                    }
                    if let note = card.dialectNote {
                        noteCard(icon: "map.fill", label: "Regional Variations", text: note, color: .blue)
                    }

                    Spacer().frame(height: 20)
                }
            }
            .background(Color(red: 0.97, green: 0.92, blue: 0.86).ignoresSafeArea())
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.light, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Card Details")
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

    func noteCard(icon: String, label: String, text: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(label, systemImage: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.black)
            Text(text)
                .font(.system(size: 15))
                .lineSpacing(4)
                .foregroundColor(.black)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.08))
        .cornerRadius(14)
        .padding(.horizontal, 24)
    }
}

// MARK: - WithScreenWidth

struct WithScreenWidth<Content: View>: View {
    @State private var width: CGFloat = UIScreen.main.bounds.width
    let content: (CGFloat) -> Content

    init(@ViewBuilder content: @escaping (CGFloat) -> Content) {
        self.content = content
    }

    var body: some View {
        content(width)
            .background(GeometryReader { geo in
                Color.clear.onAppear { width = geo.size.width }
            })
    }
}

// MARK: - Language Chart View

struct LanguageChartView: View {
    @EnvironmentObject var store: StudyStore
    let language: String

    // One data point per entry
    struct Point: Identifiable {
        let id = UUID()
        let day: Int
        let week: Double
        let score: Double
        let category: String
    }
    
    var baseEntries: [DataEntry] {
        store.dataEntries(for: language)
    }

    var firstDate: Date? {
        baseEntries.first?.date
    }
    
    func day(for date: Date) -> Int {
        guard let first = firstDate else {
            return 0
        }
        return Int(date.timeIntervalSince(first) / (1 * 24 * 60 * 60))
    }
    
    func week(for date: Date) -> Double {
        guard let first = firstDate else {
            return 0
        }
        return date.timeIntervalSince(first) / (7 * 24 * 60 * 60)
    }
    
    var allPoints: [Point] {
        guard !baseEntries.isEmpty else {
            return []
        }
        
        let lastDate = baseEntries.map { $0.date }.max() ?? Date()
        let totalDays = day(for: lastDate)
        let useWeeks = totalDays > 14
        
        var points: [Point] = []
        
        let categories = Array(Set(baseEntries.map {$0.category})).sorted()
        
            for category in categories {
                let catEntires = baseEntries.filter { $0.category == category }
                for entry in catEntires {
                    points.append(Point(day: day(for: entry.date), week: week(for: entry.date), score: entry.total, category: entry.category))
                }
            }
        
        let grouped = Dictionary(grouping: baseEntries) { entry in
            if useWeeks {
                return floor(week(for: entry.date))
            } else {
                return Double(day(for: entry.date))
            }
        }
        
        for (timeVal, entries) in grouped.sorted(by: { $0.key < $1.key }) {
            let avg = entries.map { $0.total}.reduce(0, +) / Double(entries.count)
            
            points.append(
                Point(
                    day: useWeeks ? Int(timeVal * 7) : Int(timeVal),
                    week: useWeeks ? timeVal : timeVal/7,
                    score: avg,
                    category: "Average"
                )
            )
        }
        
        return points
    }

    var currentScore: Double {
        store.preparednessScore(for: language)
    }
    
    var categoryScores: [String: Double] {
        store.categoryScores(for: language)
    }
    
    func categoryColours(for category: String) -> Color {
        category == "Average" ? .black : categoryColor(for: category)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(language)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.black)
                Spacer()
                Text("\(Int(currentScore))%")
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundColor(currentScore >= 70 ? .green : currentScore >= 40 ? .orange : .red)
            }

            if allPoints.isEmpty {
                // No data yet — show placeholder
                VStack(spacing: 8) {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.system(size: 28))
                        .foregroundColor(.green.opacity(0.4))
                    Text("Go over to study tab to start tracking progress")
                        .font(.system(size: 12))
                        .foregroundColor(Color(red: 0.35, green: 0.35, blue: 0.35))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 140)
                .background(Color(UIColor.systemGray6))
                .cornerRadius(12)
            } else {
                let totalDays = day(for: baseEntries.map({$0.date}).max() ?? Date())
                let useWeeks = totalDays > 14
                Chart {
                    // Line connecting all quiz scores over time
                    ForEach(allPoints) { point in
                        LineMark(
                            x: .value("Week", point.week),
                            y: .value("Score", point.score)
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.green, .blue.opacity(0.7)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        .interpolationMethod(.catmullRom)

                        // Dot for each data point
                        PointMark(
                            x: .value("Day", point.day),
                            y: .value("Score", point.score)
                        )
                        .foregroundStyle(categoryColor(for: point.category))
                        .symbolSize(40)
                    }

                    // 70% threshold reference line
                    RuleMark(y: .value("Target", 70))
                        .foregroundStyle(Color.green.opacity(0.4))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4]))
                        .annotation(position: .trailing) {
                            Text("70%")
                                .font(.system(size: 9))
                                .foregroundColor(.green.opacity(0.6))
                        }
                }
                .chartXScale(domain: 0 ... max(useWeeks ? 4 : 7, (allPoints.last?.week ?? 0)))
                .chartYScale(domain: 0 ... 100)
                .chartXAxis {
                    let totalDays = day(for: baseEntries.map({$0.date}).max() ?? Date())
                    let useWeeks = totalDays > 14
                    
                    AxisMarks(values: .automatic) { value in
                        AxisGridLine()
                        AxisValueLabel {
                            if let val = value.as(Double.self) {
                                if useWeeks {
                                    Text("Week \(Int(val))")
                                } else {
                                    Text("Day \(Int(val))")
                                }
                            }
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks(values: [0, 25, 50, 75, 100]) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                        AxisValueLabel {
                            if let v = value.as(Int.self) {
                                Text("\(v)%")
                                    .font(.system(size: 9))
                                    .foregroundColor(Color(red: 0.40, green: 0.40, blue: 0.40))
                            }
                        }
                    }
                }
                .frame(height: 160)
                .padding(12)
                .background(Color(UIColor.systemGray6))
                .cornerRadius(12)
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 8, y: 2)
    }
}

// MARK: - Profile View

struct ProfileView: View {
    @EnvironmentObject var store: StudyStore
    @State private var profile: UserProfile? = nil
    @State private var customCards: [Flashcard] = []
    @State private var currFrame = 0
    @State private var isAnimating = false

    @State private var reviewCards: [Flashcard] = []
    @State private var reviewLanguage = ""
    @State private var reviewCategory = ""
    @State private var showReview = false
    @State private var showAddLanguage = false
    @State private var addCardLanguage: String? = nil

    let otterFrames = ["otter-wave", "otter-wave1", "otter-wave2"]

    var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:  return "Good Morning"
        case 12..<17: return "Good Afternoon"
        default:      return "Good Evening"
        }
    }

    func preparednessScore(for language: String) -> Double {
        guard let ratings = profile?.ratings[language], !ratings.isEmpty else { return 0 }
        let total = ratings.values.reduce(0, +)
        return Double(total) / Double(ratings.count * 5) * 100
    }

    func playAnimation() {
        guard !isAnimating else { return }
        isAnimating = true
        currFrame = 0
        for i in 0..<(otterFrames.count * 2) {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.2) {
                currFrame = i % otterFrames.count
                if i == otterFrames.count * 2 - 1 { currFrame = 0; isAnimating = false }
            }
        }
    }

    func saveProfile() {
        if let profile, let encoded = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(encoded, forKey: "userProfile")
        }
    }

    func categoryCards(for language: String) -> [(category: String, card: Flashcard)] {
        let allCats = PresetCards.allCategories + CustomCategoryStore.load().map { $0.name }
        return allCats.compactMap { category in
            if let card = PresetCards.cards(for: language, category: category).first {
                return (category, card)
            }
            if let card = store.customCards.first(where: { $0.language == language && $0.category == category }) {
                return (category, card)
            }
            return nil
        }
    }

    func cards(for language: String, category: String) -> [Flashcard] {
        PresetCards.cards(for: language, category: category) +
        customCards.filter { $0.language == language && $0.category == category }
    }
    
    func allCards(for language: String) -> [Flashcard] {
        PresetCards.cards(for: language) + customCards.filter { $0.language == language}
    }

    func openReview(language: String, category: String) {
        reviewCards = cards(for: language, category: category)
        reviewLanguage = language
        reviewCategory = category
        showReview = true
    }
    
    func openReviewAll(language: String) {
        reviewCards = allCards(for: language)
        reviewLanguage = language
        showReview = true
    }

    func saveCustomCard(_ card: Flashcard) {
        store.saveCustomCard(card)
    }

    func loadData() {
        if let data = UserDefaults.standard.data(forKey: "userProfile"),
           let saved = try? JSONDecoder().decode(UserProfile.self, from: data) { profile = saved }
        if let data = UserDefaults.standard.data(forKey: "customCards"),
           let saved = try? JSONDecoder().decode([Flashcard].self, from: data) { customCards = saved }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.97, green: 0.92, blue: 0.86).ignoresSafeArea()

                ScrollView(showsIndicators: true) {
                    WithScreenWidth { screenWidth in
                        let isIPad = screenWidth > 768
                        let hPad: CGFloat      = isIPad ? 48 : 24
                        let otterSize: CGFloat = isIPad ? 250 : 130
                        let greetSize: CGFloat = isIPad ? 50 : 25
                        let nameSize: CGFloat  = isIPad ? 45 : 30
                        let secTitle: CGFloat  = isIPad ? 26 : 22
                        let badgeSize: CGFloat = isIPad ? 80 : 58
                        let cardWidth: CGFloat = isIPad ? 175 : 130

                        VStack(alignment: .leading, spacing: 32) {

                            // Greeting + Otter
                            HStack(alignment: .center, spacing: 12) {
                                VStack(alignment: .leading, spacing: 10) {
                                    Text(greeting)
                                        .font(.system(size: greetSize, weight: .bold))
                                        .foregroundColor(Color(red: 0.34, green: 0.68, blue: 0.34))
                                    Text(profile?.name ?? " ")
                                        .font(.system(size: nameSize, weight: .heavy))
                                        .foregroundColor(Color(red: 0.39, green: 0.67, blue: 0.83))
                                        .lineLimit(2)
                                        .minimumScaleFactor(0.7)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)

                                Image(otterFrames[currFrame])
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: otterSize, height: otterSize)
                                    .onAppear { playAnimation() }
                                    .onTapGesture { playAnimation() }

                                Spacer()
                            }
                            .padding(.horizontal, hPad)
                            .padding(.top, 24)

                            // Currently Learning
                            VStack(alignment: .leading, spacing: 14) {
                                Text("Currently Learning")
                                    .font(.system(size: secTitle, weight: .bold))
                                    .foregroundColor(Color(red: 0.34, green: 0.68, blue: 0.34))
                                    .padding(.horizontal, hPad)

                                ScrollView(.horizontal, showsIndicators: true) {
                                    HStack(spacing: isIPad ? 28 : 18) {
                                        ForEach(profile?.learningLanguages ?? [], id: \.self) { language in
                                            LanguageBadgeView(language: language, size: badgeSize) {
                                                profile?.learningLanguages.removeAll { $0 == language }
                                                saveProfile()
                                            }
                                        }

                                        Button { showAddLanguage = true } label: {
                                            VStack(spacing: 6) {
                                                ZStack {
                                                    Circle()
                                                        .fill(Color.blue.opacity(0.13))
                                                        .frame(width: badgeSize, height: badgeSize)
                                                    Image(systemName: "plus")
                                                        .font(.system(size: badgeSize * 0.38, weight: .semibold))
                                                        .foregroundColor(.blue)
                                                }
                                                .overlay(Circle().stroke(Color.blue.opacity(0.35), style: StrokeStyle(lineWidth: 2)))
                                                Text("Add")
                                                    .font(.system(size: badgeSize * 0.19, weight: .semibold))
                                                    .foregroundColor(.blue)
                                            }
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    .padding(.horizontal, hPad)
                                    .padding(.vertical, 4)
                                }
                            }

                            // Personal Flashcards
                            VStack(alignment: .leading, spacing: 24) {
                                Text("Personal Flashcards")
                                    .font(.system(size: secTitle, weight: .bold))
                                    .foregroundColor(Color(red: 0.34, green: 0.68, blue: 0.34))
                                    .padding(.horizontal, hPad)

                                let languages = profile?.learningLanguages ?? []

                                if languages.isEmpty {
                                    Text("Add a language above to see flashcards")
                                        .foregroundColor(Color(red: 0.40, green: 0.40, blue: 0.40))
                                        .padding(.horizontal, hPad)
                                } else {
                                    ForEach(languages, id: \.self) { language in
                                        let catCards = categoryCards(for: language)

                                        VStack(alignment: .leading, spacing: 10) {
                                            HStack {
                                                Text(language)
                                                    .font(.system(size: isIPad ? 20 : 17, weight: .semibold))
                                                    .foregroundColor(.blue)
                                                Spacer()
                                                Text("Study All →")
                                                    .font(.system(size: isIPad ? 13 : 10))
                                                    .foregroundColor(.blue)
                                                    .underline()
                                                    .onTapGesture {
                                                        openReviewAll(language: language)
                                                    }
                                            }
                                            .padding(.horizontal, hPad)

                                            ScrollView(.horizontal, showsIndicators: true) {
                                                HStack(spacing: 12) {
                                                    ForEach(catCards, id: \.card.id) { item in
                                                        CategoryCardView(
                                                            card: item.card,
                                                            categoryColor: categoryColor(for: item.category),
                                                            width: cardWidth
                                                        ) {
                                                            openReview(language: language, category: item.category)
                                                        }
                                                    }

                                                    AddCustomCardButton(width: cardWidth) {
                                                        addCardLanguage = language
                                                    }
                                                }
                                                .padding(.horizontal, hPad)
                                            }
                                        }
                                    }
                                }
                            }

                            // Language Preparedness
                            VStack(alignment: .leading, spacing: 14) {
                                Text("Language Preparedness")
                                    .font(.system(size: secTitle, weight: .bold))
                                    .foregroundColor(Color(red: 0.34, green: 0.68, blue: 0.34))
                                    .padding(.horizontal, hPad)

                                VStack(spacing: 20) {
                                    ForEach(profile?.learningLanguages ?? [], id: \.self) { language in
                                        LanguageChartView(language: language)
                                    }
                                }
                                .padding(.horizontal, hPad)
                            }

                            Spacer().frame(height: 30)
                        }
                    }
                }
            }
            .onAppear { loadData() }
            .navigationDestination(isPresented: $showReview) {
                FlipCardReviewView(cards: reviewCards, language: reviewLanguage, category: reviewCategory)
            }
            .sheet(isPresented: $showAddLanguage) {
                AddLanguageModal(
                    learningLanguages: Binding(
                        get: { profile?.learningLanguages ?? [] },
                        set: { newLanguages in
                            if profile != nil { profile!.learningLanguages = newLanguages }
                        }
                    )
                )
            }
            .sheet(item: Binding(
                get: { addCardLanguage.map { LanguageID(id: $0) } },
                set: { addCardLanguage = $0?.id }
            )) { langID in
                AddCustomCardModal(language: langID.id) { card in
                    saveCustomCard(card)
                }
            }
        }
    }

    struct LanguageID: Identifiable { let id: String }
    struct WidthPreferenceKey: PreferenceKey {
        nonisolated(unsafe) static var defaultValue: CGFloat = 0
        static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
    }
}
