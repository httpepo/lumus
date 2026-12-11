import AppKit
import SwiftUI

struct ShaderCodeEditor: NSViewRepresentable {
    private enum Metrics {
        static let fontSize = 13.0
        static let inset = NSSize(width: LumusSpacing.medium, height: LumusSpacing.medium)
    }

    @Binding var source: String

    func makeCoordinator() -> ShaderCodeCoordinator {
        ShaderCodeCoordinator(source: $source)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSTextView.scrollableTextView()
        scrollView.drawsBackground = false
        scrollView.hasHorizontalScroller = true
        guard let textView = scrollView.documentView as? NSTextView else { return scrollView }
        configure(textView)
        keepLinesUnwrapped(in: textView)
        textView.string = source
        textView.delegate = context.coordinator
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        context.coordinator.source = $source
        guard let textView = scrollView.documentView as? NSTextView, textView.string != source else { return }
        context.coordinator.replaceText(of: textView, with: source)
    }

    private func configure(_ textView: NSTextView) {
        textView.font = .monospacedSystemFont(ofSize: Metrics.fontSize, weight: .regular)
        textView.textColor = NSColor(LumusColor.ink900)
        textView.insertionPointColor = NSColor(LumusColor.ink900)
        textView.drawsBackground = false
        textView.textContainerInset = Metrics.inset
        textView.isRichText = false
        textView.importsGraphics = false
        textView.allowsUndo = true
        textView.smartInsertDeleteEnabled = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false
        textView.isContinuousSpellCheckingEnabled = false
        textView.isGrammarCheckingEnabled = false
        textView.isAutomaticLinkDetectionEnabled = false
        textView.isAutomaticDataDetectionEnabled = false
        textView.isAutomaticTextCompletionEnabled = false
        textView.setAccessibilityLabel(String(localized: "Código da animação"))
    }

    private func keepLinesUnwrapped(in textView: NSTextView) {
        let unbounded = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.isHorizontallyResizable = true
        textView.maxSize = unbounded
        textView.textContainer?.widthTracksTextView = false
        textView.textContainer?.containerSize = unbounded
    }
}

@MainActor
final class ShaderCodeCoordinator: NSObject, NSTextViewDelegate {
    private static let indentation = "    "

    var source: Binding<String>

    init(source: Binding<String>) {
        self.source = source
    }

    func textDidChange(_ notification: Notification) {
        guard let textView = notification.object as? NSTextView else { return }
        source.wrappedValue = textView.string
    }

    func textView(_ textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        guard selector == #selector(NSResponder.insertTab(_:)) else { return false }
        textView.insertText(Self.indentation, replacementRange: textView.selectedRange())
        return true
    }

    func replaceText(of textView: NSTextView, with text: String) {
        let whole = NSRange(location: 0, length: (textView.string as NSString).length)
        textView.insertText(text, replacementRange: whole)
        textView.setSelectedRange(NSRange(location: 0, length: 0))
        textView.scrollRangeToVisible(NSRange(location: 0, length: 0))
    }
}
