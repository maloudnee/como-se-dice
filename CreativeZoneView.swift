import SwiftUI
import PencilKit
import PhotosUI

// MARK: - Scrapbook Page Model

struct ScrapbookPage: Identifiable, Codable, Hashable {
    let id: UUID
    var language: String
    var title: String
    var photos: [PlacedPhoto]
    var drawingData: Data?
    var thumbnailData: Data? // Flattened overview of the canvas
    var createdAt: Date

    init(language: String, title: String = "") {
        self.id = UUID()
        self.language = language
        self.title = title.isEmpty ? "\(language) Notes" : title
        self.photos = []
        self.drawingData = nil
        self.thumbnailData = nil
        self.createdAt = Date()
    }
}

// MARK: - Placed Photo Model
struct PlacedPhoto: Identifiable, Codable, Hashable {
    let id: UUID
    var imageData: Data
    var x: Double
    var y: Double
    var scale: Double

    init(data: Data, x: Double, y: Double) {
        self.id = UUID()
        self.imageData = data
        self.x = x
        self.y = y
        self.scale = 1.0
    }
}

// MARK: - Creative Zone View

struct CreativeZoneView: View {
    @State private var pages: [ScrapbookPage] = []
    @State private var selectedPage: ScrapbookPage? = nil
    @State private var learningLanguages: [String] = []

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                ForEach(learningLanguages, id: \.self) { language in
                    let languagePages = pages.filter { $0.language == language }

                    VStack(alignment: .leading, spacing: 12) {
                        Text(language)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.green)
                            .padding(.horizontal, 24)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(languagePages) { page in
                                    ScrapbookThumbnail(page: page)
                                        .onTapGesture { selectedPage = page }
                                }

                                Button {
                                    let newPage = ScrapbookPage(language: language)
                                    pages.append(newPage)
                                    savePages()
                                    selectedPage = pages.last
                                } label: {
                                    VStack(spacing: 10) {
                                        Image(systemName: "plus.circle.fill")
                                            .font(.system(size: 32))
                                        Text("New Page")
                                            .font(.system(size: 12, weight: .medium))
                                    }
                                    .foregroundColor(.green)
                                    .frame(width: 120, height: 160)
                                    .background(Color.green.opacity(0.08))
                                    .cornerRadius(14)
                                }
                            }
                            .padding(.horizontal, 24)
                        }
                    }
                }
            }
            .padding(.top, 16)
        }
        .onAppear { loadData() }
        .navigationDestination(item: $selectedPage) { page in
            ScrapbookEditorView(
                page: bindingFor(page),
                onSave: { updated in
                    if let index = pages.firstIndex(where: { $0.id == updated.id }) {
                        pages[index] = updated
                        savePages()
                    }
                },
                onDelete: { deleted in
                    pages.removeAll { $0.id == deleted.id }
                    savePages()
                    selectedPage = nil
                }
            )
        }
    }

    func bindingFor(_ page: ScrapbookPage) -> Binding<ScrapbookPage> {
        Binding(
            get: { pages.first(where: { $0.id == page.id }) ?? page },
            set: { updated in
                if let index = pages.firstIndex(where: { $0.id == updated.id }) {
                    pages[index] = updated
                }
            }
        )
    }

    func loadData() {
        if let data = UserDefaults.standard.data(forKey: "userProfile"),
           let profile = try? JSONDecoder().decode(UserProfile.self, from: data) {
            learningLanguages = profile.learningLanguages
        }
        if let data = UserDefaults.standard.data(forKey: "scrapbookPages"),
           let saved = try? JSONDecoder().decode([ScrapbookPage].self, from: data) {
            pages = saved
        }
    }

    func savePages() {
        if let encoded = try? JSONEncoder().encode(pages) {
            UserDefaults.standard.set(encoded, forKey: "scrapbookPages")
        }
    }
}

// MARK: - Scrapbook Thumbnail

struct ScrapbookThumbnail: View {
    let page: ScrapbookPage

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.white)
                    .shadow(color: .black.opacity(0.08), radius: 4, y: 2)

                if let thumbData = page.thumbnailData, let uiImage = UIImage(data: thumbData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: "photo.fill")
                        .font(.system(size: 28))
                        .foregroundColor(.gray.opacity(0.2))
                }
            }
            .frame(width: 120, height: 140)
            .clipped()
            .cornerRadius(10)

            Text(page.title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.black)
                .lineLimit(1)
                .frame(width: 120)
        }
    }
}

// MARK: - Scrapbook Editor View

struct ScrapbookEditorView: View {
    @Binding var page: ScrapbookPage
    let onSave: (ScrapbookPage) -> Void
    let onDelete: (ScrapbookPage) -> Void
    @Environment(\.dismiss) var dismiss

    @State private var canvas = FingerPassthroughCanvas()
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var showDeleteConfirm = false
    @State private var isDrawingMode = true
    @State private var selectedTool: PKInkingTool.InkType = .pen
    @State private var selectedColor: Color = .black
    @State private var strokeWidth: CGFloat = 3

    let toolColors: [Color] = [.black, .red, .blue, .green, .orange, .purple, .brown, .white]

    var body: some View {
        ZStack {
            Color(red: 0.97, green: 0.92, blue: 0.86).ignoresSafeArea()

            VStack(spacing: 0) {
                // Canvas Area
                ZStack {
                    Color.white
                    
                    // Drawing Layer (below photos so pencil draws under them)
                    DrawingCanvasView(
                        canvas: $canvas,
                        drawingData: page.drawingData,
                        tool: selectedTool,
                        color: selectedColor,
                        width: strokeWidth
                    )
                    // pencilOnly policy means fingers pass through to SwiftUI views above

                    // Photos Layer (on top so finger gestures reach them)
                    ForEach($page.photos) { $photo in
                        PlacedPhotoView(photo: $photo) {
                            page.photos.removeAll { $0.id == photo.id }
                        }
                    }
                }
                .frame(height: 480)
                .clipped()

                // Toolbar
                VStack(spacing: 0) {
                    Divider()
                    HStack(spacing: 16) {
                        PhotosPicker(selection: $selectedPhotos, matching: .images) {
                            ToolbarButtonView(icon: "photo.on.rectangle", label: "Photos", color: .blue)
                        }

                        Button {
                            selectedTool = .pen;
                            isDrawingMode = true
                        } label: {
                            ToolbarButtonView(icon: "pencil", label: "Pen", color: selectedTool == .pen && isDrawingMode ? .blue : .gray)
                        }

                        Button { selectedTool = .marker; isDrawingMode = true } label: {
                            ToolbarButtonView(icon: "highlighter", label: "Marker", color: selectedTool == .marker && isDrawingMode ? .orange : .gray)
                        }

                        Button { isDrawingMode = false; canvas.tool = PKEraserTool(.bitmap) } label: {
                            ToolbarButtonView(icon: "eraser.fill", label: "Erase", color: !isDrawingMode ? .red : .gray)
                        }

                        Button {
                            saveDrawing()
                            updateThumbnail()
                            onSave(page)
                            dismiss()
                        } label: {
                            ToolbarButtonView(icon: "checkmark.circle.fill", label: "Save", color: .green)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)

                    // Color and Stroke Picker
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(toolColors, id: \.self) { color in
                                Button { selectedColor = color; isDrawingMode = true } label: {
                                    Circle().fill(color).frame(width: 28, height: 28)
                                        .overlay(Circle().stroke(selectedColor == color ? Color.blue : Color.gray.opacity(0.3), lineWidth: 2))
                                }
                            }
                            Divider().frame(height: 24)
                            ForEach([2.0, 4.0, 8.0, 14.0] as [CGFloat], id: \.self) { width in
                                Button { strokeWidth = width } label: {
                                    ZStack {
                                        Circle().stroke(strokeWidth == width ? Color.blue : Color.clear, lineWidth: 2).frame(width: 30, height: 30)
                                        Circle().fill(Color.black).frame(width: width * 2, height: width * 2)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 12)
                    }
                }
                .background(Color.white)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(page.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.black)
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(role: .destructive) { showDeleteConfirm = true } label: {
                    Image(systemName: "trash").foregroundColor(.red)
                }
            }
        }
        .confirmationDialog("Delete page?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { onDelete(page) }
        }
        .onChange(of: selectedPhotos) { _, newItems in
            Task {
                for item in newItems {
                    if let data = try? await item.loadTransferable(type: Data.self) {
                        let offset = Double(page.photos.count * 15)
                        let newPhoto = PlacedPhoto(data: data, x: 200 + offset, y: 240 + offset)
                        page.photos.append(newPhoto)
                    }
                }
                selectedPhotos = []
            }
        }
    }

    func saveDrawing() {
        page.drawingData = canvas.drawing.dataRepresentation()
    }

    @MainActor
    func updateThumbnail() {
        let renderer = ImageRenderer(content:
            ZStack {
                Color.white
                ForEach(page.photos) { photo in
                    if let uiImage = UIImage(data: photo.imageData) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 200)
                            .scaleEffect(photo.scale)
                            .position(x: photo.x, y: photo.y)
                    }
                }
                if let data = page.drawingData, let drawing = try? PKDrawing(data: data) {
                    Image(uiImage: drawing.image(from: CGRect(x: 0, y: 0, width: 400, height: 480), scale: 1.0))
                        .resizable()
                }
            }
            .frame(width: 400, height: 480)
        )
        if let uiImage = renderer.uiImage {
            page.thumbnailData = uiImage.jpegData(compressionQuality: 0.6)
        }
    }
}

// MARK: - Placed Photo View

struct PlacedPhotoView: View {
    @Binding var photo: PlacedPhoto
    var onDelete: () -> Void

    var body: some View {
        if let uiImage = UIImage(data: photo.imageData) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFit()
                .frame(width: 200)
                .scaleEffect(photo.scale)
                .position(x: photo.x, y: photo.y)
                .gesture(
                    SimultaneousGesture(
                        DragGesture(minimumDistance: 1)
                            .onChanged { value in
                                photo.x = value.location.x
                                photo.y = value.location.y
                            },
                        MagnificationGesture()
                            .onChanged { value in
                                photo.scale = max(0.2, value)
                            }
                    )
                )
                .contextMenu {
                    Button(role: .destructive, action: onDelete) {
                        Label("Delete Photo", systemImage: "trash")
                    }
                }
        }
    }
}

// MARK: - Finger-transparent Canvas
// Subclass that ignores finger touches so they fall through to SwiftUI photo views,
// while still receiving Apple Pencil input for drawing.
class FingerPassthroughCanvas: PKCanvasView {
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        guard super.point(inside: point, with: event) else { return false }
        // If there's no event (layout pass) always return true so the canvas
        // stays in the responder chain and pencil events can reach it.
        guard let touches = event?.allTouches, !touches.isEmpty else {
            return true
        }
        // Block only if every touch is a direct finger touch — pencil gets through.
        let hasNonFinger = touches.contains(where: { $0.type != .direct })
        return hasNonFinger
    }
}

// MARK: Drawing Canvas View
struct DrawingCanvasView: UIViewRepresentable {
    @Binding var canvas: FingerPassthroughCanvas
    let drawingData: Data?
    let tool: PKInkingTool.InkType
    let color: Color
    let width: CGFloat

    func makeUIView(context: Context) -> FingerPassthroughCanvas {
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        canvas.drawingPolicy = .anyInput  // FingerPassthroughCanvas handles finger blocking
        canvas.overrideUserInterfaceStyle = .light
        if let data = drawingData, let drawing = try? PKDrawing(data: data) {
            canvas.drawing = drawing
        }
        return canvas
    }

    func updateUIView(_ uiView: FingerPassthroughCanvas, context: Context) {
        uiView.tool = PKInkingTool(tool, color: UIColor(color), width: width)
    }
}

struct ToolbarButtonView: View {
    let icon: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 3) {
            Image(systemName: icon).font(.system(size: 20))
            Text(label).font(.system(size: 9))
        }
        .foregroundColor(color)
        .frame(maxWidth: .infinity)
    }
}
