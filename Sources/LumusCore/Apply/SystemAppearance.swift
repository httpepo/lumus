import AppKit

public extension Appearance {
    init(_ system: NSAppearance) {
        let match = system.bestMatch(from: [.aqua, .darkAqua])
        self = match == .darkAqua ? .dark : .light
    }
}
