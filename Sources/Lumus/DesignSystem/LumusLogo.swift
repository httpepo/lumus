import AppKit
import os
import SwiftUI

struct LumusLogo: View {
    private enum Symbol {
        static let resource = "Symbol"
        static let fileExtension = "svg"
    }

    private static let log = Logger(subsystem: "local.lumus.app", category: "design-system")
    private static let symbol = loadSymbol()

    let size: CGFloat

    var body: some View {
        symbolImage
            .frame(width: size, height: size)
            .accessibilityElement()
            .accessibilityLabel(LumusWordmark.name)
    }

    @ViewBuilder
    private var symbolImage: some View {
        if let symbol = Self.symbol {
            Image(nsImage: symbol)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .foregroundStyle(LumusColor.ink900)
        }
    }

    private static func loadSymbol() -> NSImage? {
        guard let url = Bundle.main.url(forResource: Symbol.resource, withExtension: Symbol.fileExtension),
              let image = NSImage(contentsOf: url)
        else {
            log.error("Lumus has no \(Symbol.resource, privacy: .public) image in its resources, so the logo is empty")
            return nil
        }
        return image
    }
}

struct LumusWordmark: View {
    private enum Metrics {
        static let spacing = LumusSpacing.small
    }

    static let name = "Lumus"

    let style: LumusTextStyle

    init(style: LumusTextStyle = .heading) {
        self.style = style
    }

    var body: some View {
        HStack(spacing: Metrics.spacing) {
            LumusLogo(size: style.lineHeight)
            Text(Self.name)
                .lumusTextStyle(style)
                .foregroundStyle(LumusColor.ink900)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.name)
    }
}
