import LumusCore
import SwiftUI

struct ElementCanvas: View {
    static let coordinateSpace = "element-canvas"

    @Bindable var model: EditorModel
    @State private var snap: CenterSnap?
    @State private var editingTextID: WallpaperElement.ID?
    @FocusState private var isFocused: Bool

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                interactiveLayer(canvas: geometry.size)
                inlineEditor(canvas: geometry.size)
            }
            .coordinateSpace(.named(Self.coordinateSpace))
        }
    }

    private func interactiveLayer(canvas: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            Color.clear
                .contentShape(.rect)
                .onTapGesture(perform: clearSelection)
            ForEach(model.design.elements) { element in
                ElementHitArea(
                    element: element,
                    placement: ElementPlacement(element: element, canvas: canvas),
                    model: model,
                    snap: $snap,
                    onEditText: { beginEditingText(element) },
                )
            }
            if let selected = model.selectedElement, selected.id != editingTextID {
                SelectionFrame(element: selected, placement: ElementPlacement(element: selected, canvas: canvas)) {
                    model.resizeElement(selected.id, to: $0)
                }
            }
            CenterGuides(snap: snap, canvas: canvas)
        }
        .focusable()
        .focused($isFocused)
        .focusEffectDisabled()
        .onDeleteCommand(perform: model.removeSelectedElement)
        .onExitCommand(perform: clearSelection)
        .onChange(of: model.selectedElementID) { _, id in
            if id != nil, editingTextID == nil {
                isFocused = true
            }
        }
    }

    @ViewBuilder
    private func inlineEditor(canvas: CGSize) -> some View {
        if let editingTextID, let element = model.design.element(withID: editingTextID), element.textContent != nil {
            InlineTextField(
                text: textBinding(of: editingTextID),
                placement: ElementPlacement(element: element, canvas: canvas),
                onCommit: commitEditingText,
                onFocusLoss: stopEditingText,
            )
        }
    }

    private func textBinding(of id: WallpaperElement.ID) -> Binding<String> {
        Binding(
            get: { model.design.element(withID: id)?.textContent?.text ?? "" },
            set: { newText in
                model.editElement(id) { element in
                    guard var text = element.textContent else { return }
                    text.text = newText
                    element.content = .text(text)
                }
            },
        )
    }

    private func beginEditingText(_ element: WallpaperElement) {
        guard element.textContent != nil else { return }
        model.select(element.id)
        editingTextID = element.id
    }

    private func commitEditingText() {
        stopEditingText()
        isFocused = true
    }

    private func stopEditingText() {
        guard let editingTextID else { return }
        self.editingTextID = nil
        model.finishEditingText(editingTextID)
    }

    private func clearSelection() {
        stopEditingText()
        model.select(nil)
        isFocused = true
    }
}

private struct ElementPlacement {
    let frame: CGRect
    let canvas: CGSize

    init(element: WallpaperElement, canvas: CGSize) {
        frame = ElementLayout.frame(of: element, canvas: canvas)
        self.canvas = canvas
    }

    var center: CGPoint {
        CGPoint(x: frame.midX, y: frame.midY)
    }
}

private enum CanvasMetrics {
    static let dragThreshold = 1.0
    static let hoverOutlineOpacity = 0.5
    static let outlineWidth = 1.5
    static let guideWidth = 1.0
    static let handleSize = 10.0
    static let handleBorderWidth = 1.0
    static let handleHitInset = -6.0
}

private struct ElementHitArea: View {
    let element: WallpaperElement
    let placement: ElementPlacement
    let model: EditorModel
    @Binding var snap: CenterSnap?
    let onEditText: () -> Void
    @State private var moveStart: ElementPosition?
    @State private var isHovered = false

    var body: some View {
        Rectangle()
            .fill(.clear)
            .overlay { hoverOutline }
            .frame(width: placement.frame.width, height: placement.frame.height)
            .contentShape(.rect)
            .pointerStyle(moveStart == nil ? .grabIdle : .grabActive)
            .onHover { isHovered = $0 }
            .gesture(moveGesture)
            .simultaneousGesture(TapGesture(count: 2).onEnded(onEditText))
            .simultaneousGesture(TapGesture().onEnded { model.select(element.id) })
            .accessibilityElement()
            .accessibilityLabel(element.accessibilityTitle)
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { model.select(element.id) }
            .position(placement.center)
    }

    private var isSelected: Bool {
        model.selectedElementID == element.id
    }

    @ViewBuilder
    private var hoverOutline: some View {
        if isHovered, !isSelected {
            Rectangle()
                .strokeBorder(LumusColor.borderStrong.opacity(CanvasMetrics.hoverOutlineOpacity))
                .allowsHitTesting(false)
        }
    }

    private var moveGesture: some Gesture {
        DragGesture(
            minimumDistance: CanvasMetrics.dragThreshold,
            coordinateSpace: .named(ElementCanvas.coordinateSpace),
        )
        .onChanged { value in
            let start = moveStart ?? element.position
            if moveStart == nil {
                moveStart = start
                model.select(element.id)
            }
            let moved = ElementPosition(
                x: start.x + value.translation.width / placement.canvas.width,
                y: start.y + value.translation.height / placement.canvas.height,
            )
            let snapped = CenterSnap(snapping: moved)
            snap = snapped
            model.moveElement(element.id, to: snapped.position)
        }
        .onEnded { _ in
            moveStart = nil
            snap = nil
        }
    }
}

private struct SelectionFrame: View {
    private struct ResizeStart {
        let size: Double
        let center: CGPoint
        let distance: Double
    }

    let element: WallpaperElement
    let placement: ElementPlacement
    let onResize: (Double) -> Void
    @State private var resizeStart: ResizeStart?

    var body: some View {
        Rectangle()
            .strokeBorder(LumusColor.borderStrong, lineWidth: CanvasMetrics.outlineWidth)
            .allowsHitTesting(false)
            .overlay(alignment: .bottomTrailing) { handle }
            .frame(width: placement.frame.width, height: placement.frame.height)
            .position(placement.center)
    }

    private var handle: some View {
        Circle()
            .fill(LumusColor.white)
            .overlay(Circle().strokeBorder(LumusColor.borderStrong, lineWidth: CanvasMetrics.handleBorderWidth))
            .frame(width: CanvasMetrics.handleSize, height: CanvasMetrics.handleSize)
            .contentShape(.rect.inset(by: CanvasMetrics.handleHitInset))
            .pointerStyle(.frameResize(position: .bottomTrailing))
            .gesture(resizeGesture)
            .offset(x: CanvasMetrics.handleSize / 2, y: CanvasMetrics.handleSize / 2)
            .accessibilityHidden(true)
    }

    private var resizeGesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named(ElementCanvas.coordinateSpace))
            .onChanged { value in
                let start = resizeStart ?? ResizeStart(
                    size: element.size,
                    center: placement.center,
                    distance: Self.distance(from: placement.center, to: value.startLocation),
                )
                resizeStart = start
                guard start.distance > 0 else { return }
                let distance = Self.distance(from: start.center, to: value.location)
                onResize(start.size * distance / start.distance)
            }
            .onEnded { _ in resizeStart = nil }
    }

    private static func distance(from center: CGPoint, to point: CGPoint) -> Double {
        hypot(point.x - center.x, point.y - center.y)
    }
}

private struct CenterGuides: View {
    let snap: CenterSnap?
    let canvas: CGSize

    var body: some View {
        ZStack(alignment: .topLeading) {
            if snap?.isOnVerticalCenterLine == true {
                guide(width: CanvasMetrics.guideWidth, height: canvas.height)
            }
            if snap?.isOnHorizontalCenterLine == true {
                guide(width: canvas.width, height: CanvasMetrics.guideWidth)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func guide(width: Double, height: Double) -> some View {
        Rectangle()
            .fill(LumusColor.borderStrong)
            .frame(width: width, height: height)
            .position(x: canvas.width / 2, y: canvas.height / 2)
    }
}

private struct InlineTextField: View {
    private enum Metrics {
        static let maximumWidthFraction = 0.6
        static let minimumWidth = 160.0
        static let ringWidth = 2.0
    }

    @Binding var text: String
    let placement: ElementPlacement
    let onCommit: () -> Void
    let onFocusLoss: () -> Void
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField("Texto", text: $text)
            .textFieldStyle(.plain)
            .lumusTextStyle(.body)
            .fontWeight(.semibold)
            .foregroundStyle(LumusColor.ink900)
            .multilineTextAlignment(.center)
            .focused($isFocused)
            .onSubmit(onCommit)
            .onExitCommand(perform: onCommit)
            .onAppear { isFocused = true }
            .onChange(of: isFocused) { _, isFocused in
                if !isFocused {
                    onFocusLoss()
                }
            }
            .padding(.horizontal, LumusSpacing.medium)
            .padding(.vertical, LumusSpacing.small)
            .background(.regularMaterial, in: .capsule)
            .overlay(Capsule().strokeBorder(LumusColor.borderStrong, lineWidth: Metrics.ringWidth))
            .frame(width: width)
            .position(placement.center)
    }

    private var width: Double {
        min(max(placement.frame.width, Metrics.minimumWidth), placement.canvas.width * Metrics.maximumWidthFraction)
    }
}
