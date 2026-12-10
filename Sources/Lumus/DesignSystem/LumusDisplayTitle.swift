import SwiftUI

struct LumusDisplayTitle: View {
    private static let wordSpace = " "

    let words: String
    let emphasis: String
    let size: CGFloat

    init(_ words: String, emphasis: String, size: CGFloat = LumusTextStyle.display.size) {
        self.words = words
        self.emphasis = emphasis
        self.size = size
    }

    var body: some View {
        Text("\(wordsRun)\(emphasisRun)")
            .tracking(display.tracking)
            .lineHeight(.exact(points: display.lineHeight))
            .foregroundStyle(LumusColor.ink900)
    }

    private var display: LumusTextStyle {
        LumusTextStyle.display.resized(to: size)
    }

    private var wordsRun: Text {
        Text(verbatim: words + Self.wordSpace).font(display.font)
    }

    private var emphasisRun: Text {
        Text(verbatim: emphasis).font(LumusTextStyle.displayItalic.resized(to: size).font)
    }
}
