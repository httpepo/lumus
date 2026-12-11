import LumusCore

extension WallpaperElement {
    var textContent: TextElement? {
        guard case let .text(text) = content else { return nil }
        return text
    }

    var emojiContent: EmojiElement? {
        guard case let .emoji(emoji) = content else { return nil }
        return emoji
    }

    var imageContent: ImageElement? {
        guard case let .image(image) = content else { return nil }
        return image
    }

    var layerTitle: String {
        switch content {
        case let .text(text): text.text.isEmpty ? String(localized: "Texto vazio") : text.text
        case let .emoji(emoji): emoji.character
        case .image: String(localized: "Imagem")
        }
    }

    var kindTitle: String {
        switch content {
        case .text: String(localized: "Texto")
        case .emoji: String(localized: "Emoji")
        case .image: String(localized: "Imagem")
        }
    }

    var systemImage: String {
        switch content {
        case .text: "textformat"
        case .emoji: "face.smiling"
        case .image: "photo"
        }
    }

    var accessibilityTitle: String {
        switch content {
        case let .text(text): String(localized: "Texto: \(text.text)")
        case let .emoji(emoji): String(localized: "Emoji: \(emoji.character)")
        case .image: String(localized: "Imagem")
        }
    }
}

extension Appearance {
    var title: String {
        switch self {
        case .light: String(localized: "Claro")
        case .dark: String(localized: "Escuro")
        }
    }

    var systemImage: String {
        switch self {
        case .light: "sun.max"
        case .dark: "moon"
        }
    }
}

extension ImageAssetError {
    var message: String {
        switch self {
        case let .unreadable(detail): String(localized: "O Lumus não conseguiu ler o arquivo. \(detail)")
        case .notAnImage: String(localized: "Esse arquivo não é uma imagem que o Lumus consiga abrir.")
        case let .writeFailed(detail): String(localized: "O Lumus não conseguiu guardar uma cópia da imagem. \(detail)")
        }
    }
}
