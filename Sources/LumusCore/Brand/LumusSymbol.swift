import AppKit

public enum LumusSymbol {
    public static let markup = ""

    public static func makeImage() -> NSImage? {
        NSImage(data: Data(markup.utf8))
    }
}
