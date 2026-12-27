import Foundation

public enum ControlUsageError: Error, Equatable, CustomStringConvertible {
    case unknownCommand(String?)
    case missingValue(String)
    case unknownOption(String)
    case unknownPreset(String)
    case unknownTarget(String)
    case invalidSize(String)
    case designWithPreset
    case missingLanguage
    case unknownLanguage(String)

    public var description: String {
        let detail = switch self {
        case let .unknownCommand(name): "unknown command \(name ?? "(none)")"
        case let .missingValue(option): "\(option) needs a value"
        case let .unknownOption(option): "unknown option \(option)"
        case let .unknownPreset(name): "unknown preset \(name), use one of \(Self.presetNames)"
        case let .unknownTarget(name): "unknown target \(name), use desktop, lockScreen or screenSaver"
        case let .invalidSize(text): "invalid size \(text), use WIDTHxHEIGHT"
        case .designWithPreset: "--design replaces --preset and --text, use one or the other"
        case .missingLanguage: "language needs one of \(Self.languageNames)"
        case let .unknownLanguage(name): "unknown language \(name), use one of \(Self.languageNames)"
        }
        return """
        \(detail)
        usage:
          lumusctl export [--preset NAME] [--text TEXT] [--design FILE] [--size WxH] [--out DIR] [--still-only]
          lumusctl apply [--preset NAME] [--text TEXT] [--design FILE] [--targets desktop,lockScreen,screenSaver]
          lumusctl status
          lumusctl repair-agent
          lumusctl animation
          lumusctl stop
          lumusctl start
          lumusctl quit
          lumusctl language \(InterfaceLanguage.allCases.map(\.rawValue).joined(separator: "|"))
        --design FILE reads a saved wallpaper or a design JSON.
        --still-only writes the still and thumbnail PNGs and skips the video.
        A design that follows the system appearance also gets its -dark files.
        """
    }

    private static var presetNames: String {
        StylePreset.allCases.map(\.rawValue).joined(separator: ", ")
    }

    private static var languageNames: String {
        InterfaceLanguage.allCases.map(\.rawValue).joined(separator: ", ")
    }
}

public enum DesignSource: Equatable, Sendable {
    case preset(StylePreset, text: String)
    case file(URL)

    public var summary: String {
        switch self {
        case let .preset(preset, text): "\(preset.rawValue) \"\(text)\""
        case let .file(url): url.path
        }
    }

    public func load() throws(DesignFileError) -> SavedWallpaper {
        switch self {
        case let .preset(preset, text): SavedWallpaper(name: preset.displayName, design: preset.design(text: text))
        case let .file(url): try SavedWallpaper(contentsOf: url)
        }
    }
}

public enum ExportContents: Equatable, Sendable {
    case videoAndStills
    case stillsOnly
}

public struct ExportRequest: Equatable, Sendable {
    public let design: DesignSource
    public let size: VideoSize?
    public let folder: URL
    public let contents: ExportContents

    public init(design: DesignSource, size: VideoSize?, folder: URL, contents: ExportContents) {
        self.design = design
        self.size = size
        self.folder = folder
        self.contents = contents
    }
}

public enum ControlCommand: Equatable, Sendable {
    case export(ExportRequest)
    case apply(DesignSource, targets: Set<ApplyTarget>)
    case status
    case repairAgent
    case animation
    case stop
    case start
    case quit
    case language(InterfaceLanguage)

    private enum Option {
        static let preset = "--preset"
        static let text = "--text"
        static let design = "--design"
        static let size = "--size"
        static let out = "--out"
        static let targets = "--targets"
        static let stillOnly = "--still-only"
    }

    private struct AllowedOptions {
        static let export = AllowedOptions(
            valued: [Option.preset, Option.text, Option.design, Option.size, Option.out],
            flags: [Option.stillOnly],
        )
        static let apply = AllowedOptions(
            valued: [Option.preset, Option.text, Option.design, Option.targets],
            flags: [],
        )
        static let none = AllowedOptions(valued: [], flags: [])

        let valued: Set<String>
        let flags: Set<String>
    }

    private struct ParsedOptions {
        var values: [String: String] = [:]
        var flags: Set<String> = []
    }

    private static let defaultTargets: Set<ApplyTarget> = [.desktop, .lockScreen]
    private static let defaultExportFolder = "lumus-export"

    public static func parse(_ arguments: [String]) throws(ControlUsageError) -> ControlCommand {
        guard let name = arguments.first else { throw .unknownCommand(nil) }
        let rest = Array(arguments.dropFirst())
        switch name {
        case "export":
            return try export(parseOptions(rest, allowed: .export))
        case "apply":
            let options = try parseOptions(rest, allowed: .apply)
            let targets = try options.values[Option.targets].map(parseTargets) ?? defaultTargets
            return try .apply(designSource(options), targets: targets)
        case AnimationControl.language.rawValue:
            return try .language(parseLanguage(rest))
        default:
            _ = try parseOptions(rest, allowed: .none)
            return try optionlessCommand(named: name)
        }
    }

    private static func export(_ options: ParsedOptions) throws(ControlUsageError) -> ControlCommand {
        try .export(ExportRequest(
            design: designSource(options),
            size: options.values[Option.size].map(parseSize),
            folder: URL(filePath: options.values[Option.out] ?? defaultExportFolder),
            contents: options.flags.contains(Option.stillOnly) ? .stillsOnly : .videoAndStills,
        ))
    }

    private static func optionlessCommand(named name: String) throws(ControlUsageError) -> ControlCommand {
        switch name {
        case "status": .status
        case "repair-agent": .repairAgent
        case AnimationControl.state.rawValue: .animation
        case AnimationControl.stop.rawValue: .stop
        case AnimationControl.start.rawValue: .start
        case AnimationControl.quit.rawValue: .quit
        default: throw .unknownCommand(name)
        }
    }

    private static func parseLanguage(_ arguments: [String]) throws(ControlUsageError) -> InterfaceLanguage {
        guard let name = arguments.first else { throw .missingLanguage }
        guard let language = InterfaceLanguage(rawValue: name) else { throw .unknownLanguage(name) }
        _ = try parseOptions(Array(arguments.dropFirst()), allowed: .none)
        return language
    }

    private static func parseOptions(
        _ arguments: [String],
        allowed: AllowedOptions,
    ) throws(ControlUsageError) -> ParsedOptions {
        var options = ParsedOptions()
        var remaining = arguments[...]
        while let option = remaining.popFirst() {
            if allowed.flags.contains(option) {
                options.flags.insert(option)
                continue
            }
            guard allowed.valued.contains(option) else { throw .unknownOption(option) }
            guard let value = remaining.popFirst() else { throw .missingValue(option) }
            options.values[option] = value
        }
        return options
    }

    private static func designSource(_ options: ParsedOptions) throws(ControlUsageError) -> DesignSource {
        if let file = options.values[Option.design] {
            guard options.values[Option.preset] == nil, options.values[Option.text] == nil else {
                throw .designWithPreset
            }
            return .file(URL(filePath: file))
        }
        let presetName = options.values[Option.preset] ?? StylePreset.sky.rawValue
        guard let preset = StylePreset.allCases.first(where: {
            $0.rawValue.caseInsensitiveCompare(presetName) == .orderedSame
        }) else {
            throw .unknownPreset(presetName)
        }
        return .preset(preset, text: options.values[Option.text] ?? StylePreset.standardText)
    }

    private static func parseTargets(_ text: String) throws(ControlUsageError) -> Set<ApplyTarget> {
        var targets: Set<ApplyTarget> = []
        for name in text.split(separator: ",").map(String.init) {
            guard let target = ApplyTarget(rawValue: name) else { throw .unknownTarget(name) }
            targets.insert(target)
        }
        return targets
    }

    private static func parseSize(_ text: String) throws(ControlUsageError) -> VideoSize {
        let parts = text.lowercased().split(separator: "x").compactMap { Int($0) }
        guard parts.count == 2, let size = try? VideoSize(width: parts[0], height: parts[1]) else {
            throw .invalidSize(text)
        }
        return size
    }
}
