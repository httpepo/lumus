import Foundation

public enum InterfaceLanguage: String, CaseIterable, Sendable {
    case system
    case english = "en"
    case portuguese = "pt-BR"

    public init(appleLanguages: [String]?) {
        switch appleLanguages?.first.flatMap({ Locale.Language(identifier: $0).languageCode }) {
        case .english?: self = .english
        case .portuguese?: self = .portuguese
        default: self = .system
        }
    }

    public var appleLanguages: [String]? {
        switch self {
        case .system: nil
        case .english, .portuguese: [rawValue]
        }
    }

    public var displayName: String {
        switch self {
        case .system: String(localized: "Idioma do sistema")
        case .english: "English"
        case .portuguese: "Português (Brasil)"
        }
    }
}
