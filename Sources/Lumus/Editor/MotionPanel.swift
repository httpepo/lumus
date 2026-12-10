import LumusCore
import SwiftUI

struct MotionPanel: View {
    private static let listingFailureTitle = "Não foi possível abrir suas animações"
    private static let trashFailureTitle = "Não foi possível mover a animação para o Lixo"

    @Binding var design: WallpaperDesign
    @State private var savedAnimations: [LumusCore.CustomAnimation] = []
    @State private var editor: ShaderEditorModel?
    @State private var isImporting = false
    @State private var problem: AnimationProblem?
    @Environment(\.colorScheme) private var colorScheme
    private let library = AnimationLibrary.standard

    var body: some View {
        VStack(alignment: .leading, spacing: FieldMetrics.rowSpacing) {
            Field(title: "Animação") { choiceChips }
            actions
            Grid(
                alignment: .leading,
                horizontalSpacing: FieldMetrics.columnSpacing,
                verticalSpacing: FieldMetrics.rowSpacing,
            ) {
                GridRow {
                    PickerField(title: "Velocidade", selection: $design.motion.speed, label: \.title)
                    SliderField(title: "Intensidade", value: $design.motion.intensity, range: Motion.intensityRange)
                }
                GridRow {
                    SliderField(title: "Brilho", value: $design.motion.glow, range: Motion.unitRange)
                    SliderField(title: "Granulação", value: $design.motion.grain, range: Motion.unitRange)
                }
            }
        }
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [ShaderFile.contentType]) { choice in
            importShader(choice)
        }
        .sheet(item: $editor) { model in
            ShaderEditorSheet(model: model, library: library, onUse: use)
        }
        .animationProblemAlert($problem)
        .task { reloadLibrary() }
    }

    private var choiceChips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: FieldMetrics.itemSpacing) {
                ForEach(choices, id: \.animation) { choice in
                    let isSelected = choice.animation == design.motion.animation
                    Button { design.motion.animation = choice.animation } label: {
                        Label(choice.title, systemImage: choice.symbol)
                    }
                    .buttonStyle(AnimationChipStyle(isSelected: isSelected))
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .contextMenu { chipMenu(for: choice) }
                }
            }
        }
        .scrollIndicators(.never)
    }

    @ViewBuilder
    private func chipMenu(for choice: AnimationChoice) -> some View {
        if case let .custom(custom) = choice.animation {
            Button("Editar código…") { openEditor(for: custom) }
            if choice.isSaved {
                Button("Mover para o Lixo", role: .destructive) { moveToTrash(custom) }
            }
        }
    }

    private var actions: some View {
        HStack(spacing: FieldMetrics.itemSpacing) {
            Button("Nova animação…", systemImage: "plus") { openEditor(for: Self.newAnimation()) }
            Button("Importar .metal…", systemImage: "square.and.arrow.down") { isImporting = true }
            if let current = currentCustomAnimation {
                Button("Editar código…", systemImage: "curlybraces") { openEditor(for: current) }
            }
        }
        .buttonStyle(.lumusSecondary)
    }

    private var currentCustomAnimation: LumusCore.CustomAnimation? {
        guard case let .custom(current) = design.motion.animation else { return nil }
        return current
    }

    private var choices: [AnimationChoice] {
        MotionStyle.allCases.map { AnimationChoice(animation: .builtIn($0), isSaved: false) } + customChoices
    }

    private var customChoices: [AnimationChoice] {
        guard let current = currentCustomAnimation else {
            return savedAnimations.map { AnimationChoice(animation: .custom($0), isSaved: true) }
        }
        let saved = savedAnimations.map { saved in
            AnimationChoice(animation: .custom(saved.id == current.id ? current : saved), isSaved: true)
        }
        let isCurrentSaved = savedAnimations.contains { $0.id == current.id }
        return isCurrentSaved ? saved : [AnimationChoice(animation: .custom(current), isSaved: false)] + saved
    }

    private func openEditor(for animation: LumusCore.CustomAnimation) {
        editor = ShaderEditorModel(editing: animation, design: design, appearance: Appearance(colorScheme))
    }

    private func importShader(_ choice: Result<URL, any Error>) {
        do {
            try openEditor(for: ShaderFile(importing: choice).animation)
        } catch {
            problem = AnimationProblem(loggingTitle: ShaderFile.unreadableTitle, reason: error.reason)
        }
    }

    private func use(_ animation: LumusCore.CustomAnimation) {
        design.motion.animation = .custom(animation)
        reloadLibrary()
    }

    private func moveToTrash(_ animation: LumusCore.CustomAnimation) {
        do {
            try library.moveToTrash(animation.id)
        } catch {
            problem = AnimationProblem(loggingTitle: Self.trashFailureTitle, reason: error.reason)
            return
        }
        reloadLibrary()
    }

    private func reloadLibrary() {
        do {
            let listing = try library.animations()
            for skipped in listing.unreadable {
                AnimationProblem.log.warning(
                    "Skipped \(skipped.file.path, privacy: .public): \(skipped.reason, privacy: .public)",
                )
            }
            savedAnimations = listing.animations
        } catch {
            problem = AnimationProblem(loggingTitle: Self.listingFailureTitle, reason: error.reason)
        }
    }

    private static func newAnimation() -> LumusCore.CustomAnimation {
        LumusCore.CustomAnimation(name: AnimationTemplates.starter.name, source: AnimationTemplates.starter.source)
    }
}

private struct AnimationChoice {
    let animation: LumusCore.Animation
    let isSaved: Bool

    var title: String {
        switch animation {
        case let .builtIn(style): style.title
        case let .custom(custom): custom.name
        }
    }

    var symbol: String {
        switch animation {
        case .builtIn: "wand.and.sparkles"
        case .custom: "curlybraces"
        }
    }
}

private struct AnimationChipStyle: ButtonStyle {
    private enum Metrics {
        static let verticalPadding = 6.0
        static let borderWidth = 1.0
        static let pressedOpacity = 0.8
    }

    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .lumusTextStyle(.caption)
            .fontWeight(.semibold)
            .foregroundStyle(isSelected ? LumusColor.onAccent : LumusColor.ink900)
            .padding(.horizontal, LumusSpacing.medium)
            .padding(.vertical, Metrics.verticalPadding)
            .background(fill, in: .capsule)
            .overlay(Capsule().strokeBorder(border, lineWidth: Metrics.borderWidth))
            .opacity(configuration.isPressed ? Metrics.pressedOpacity : 1)
            .contentShape(.capsule)
    }

    private var fill: AnyShapeStyle {
        isSelected ? AnyShapeStyle(ThemedGradient.accent) : AnyShapeStyle(LumusColor.ice100)
    }

    private var border: Color {
        isSelected ? LumusColor.borderAccent : LumusColor.borderDefault
    }
}

private extension Appearance {
    init(_ colorScheme: ColorScheme) {
        self = colorScheme == .dark ? .dark : .light
    }
}
