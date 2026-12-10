import LumusCore
import SwiftUI

typealias RGBColor = LumusCore.RGBColor

extension MotionStyle {
    var title: String {
        switch self {
        case .liquid: String(localized: "Líquido")
        case .aurora: String(localized: "Aurora")
        case .mesh: String(localized: "Malha")
        }
    }
}

extension LoopSpeed {
    var title: String {
        "\(cyclesPerLoop)×"
    }
}

extension Typography {
    var title: String {
        switch self {
        case .mixed: String(localized: "Misto")
        case .sans: String(localized: "Sans")
        case .serif: String(localized: "Serifa")
        }
    }
}

extension ApplyTarget {
    var title: String {
        switch self {
        case .desktop: String(localized: "Mesa animada")
        case .lockScreen: String(localized: "Tela de bloqueio")
        case .screenSaver: String(localized: "Protetor de tela")
        }
    }
}

extension RGBColor {
    init(_ color: Color) {
        let resolved = color.resolve(in: EnvironmentValues())
        self.init(red: Double(resolved.red), green: Double(resolved.green), blue: Double(resolved.blue))
    }

    var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue)
    }
}

extension Palette {
    var gradient: LinearGradient {
        LinearGradient(colors: colors.map(\.color), startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}
