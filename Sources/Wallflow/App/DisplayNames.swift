import SwiftUI
import WallflowCore

typealias RGBColor = WallflowCore.RGBColor

extension MotionStyle {
    var title: String {
        switch self {
        case .liquid: "Líquido"
        case .aurora: "Aurora"
        case .mesh: "Malha"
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
        case .mixed: "Misto"
        case .sans: "Sans"
        case .serif: "Serifa"
        }
    }
}

extension HeadlinePosition {
    var title: String {
        switch self {
        case .top: "Topo"
        case .center: "Centro"
        case .bottom: "Base"
        }
    }
}

extension ApplyTarget {
    var title: String {
        switch self {
        case .desktop: "Mesa animada"
        case .lockScreen: "Tela de bloqueio"
        case .screenSaver: "Protetor de tela"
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
