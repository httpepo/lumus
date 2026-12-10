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
        case let .text(text): text.text.isEmpty ? "Texto vazio" : text.text
        case let .emoji(emoji): emoji.character
        case .image: "Imagem"
        }
    }

    var kindTitle: String {
        switch content {
        case .text: "Texto"
        case .emoji: "Emoji"
        case .image: "Imagem"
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
        case let .text(text): "Texto: \(text.text)"
        case let .emoji(emoji): "Emoji: \(emoji.character)"
        case .image: "Imagem"
        }
    }
}

extension Appearance {
    var title: String {
        switch self {
        case .light: "Claro"
        case .dark: "Escuro"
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
        case let .unreadable(detail): "O Lumus não conseguiu ler o arquivo. \(detail)"
        case .notAnImage: "Esse arquivo não é uma imagem que o Lumus consiga abrir."
        case let .writeFailed(detail): "O Lumus não conseguiu guardar uma cópia da imagem. \(detail)"
        }
    }
}
