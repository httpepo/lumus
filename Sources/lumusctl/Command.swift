import Foundation
import LumusCore

enum UsageError: Error, CustomStringConvertible {
    case unknownCommand(String?)
    case missingValue(String)
    case unknownOption(String)
    case unknownPreset(String)
    case unknownTarget(String)
    case invalidSize(String)

    var description: String {
        let detail = switch self {
        case let .unknownCommand(name): "unknown command \(name ?? "(none)")"
        case let .missingValue(option): "\(option) needs a value"
        case let .unknownOption(option): "unknown option \(option)"
        case let .unknownPreset(name): "unknown preset \(name), use one of \(Self.presetNames)"
        case let .unknownTarget(name): "unknown target \(name), use desktop, lockScreen or screenSaver"
        case let .invalidSize(text): "invalid size \(text), use WIDTHxHEIGHT"
        }
        return """
        \(detail)
        usage:
          lumusctl export [--preset NAME] [--text TEXT] [--size WxH] [--out DIR]
          lumusctl apply [--preset NAME] [--text TEXT] [--targets desktop,lockScreen,screenSaver]
          lumusctl status
          lumusctl repair-agent
          lumusctl animation
          lumusctl stop
          lumusctl start
        """
    }

    private static var presetNames: String {
        StylePreset.allCases.map(\.rawValue).joined(separator: ", ")
    }
}

struct DesignRequest {
    let preset: StylePreset
    let text: String

    var design: WallpaperDesign {
        preset.design(text: text)
    }
}

enum Command {
    case export(DesignRequest, size: VideoSize?, folder: URL)
    case apply(DesignRequest, targets: Set<ApplyTarget>)
    case status
    case repairAgent
    case animation
    case stop
    case start

    private static let defaultTargets: Set<ApplyTarget> = [.desktop, .lockScreen]
    private static let defaultExportFolder = "lumus-export"

    static func parse(_ arguments: [String]) throws(UsageError) -> Command {
        guard let name = arguments.first else { throw .unknownCommand(nil) }
        let options = try parseOptions(Array(arguments.dropFirst()))
        switch name {
        case "export":
            return try .export(
                designRequest(options),
                size: options["--size"].map(parseSize) ?? nil,
                folder: URL(filePath: options["--out"] ?? defaultExportFolder),
            )
        case "apply":
            return try .apply(designRequest(options), targets: options["--targets"].map(parseTargets) ?? defaultTargets)
        case "status":
            return .status
        case "repair-agent":
            return .repairAgent
        case AnimationControl.state.rawValue:
            return .animation
        case AnimationControl.stop.rawValue:
            return .stop
        case AnimationControl.start.rawValue:
            return .start
        default:
            throw .unknownCommand(name)
        }
    }

    private static func parseOptions(_ arguments: [String]) throws(UsageError) -> [String: String] {
        let known: Set = ["--preset", "--text", "--size", "--out", "--targets"]
        var options: [String: String] = [:]
        var remaining = arguments[...]
        while let option = remaining.popFirst() {
            guard known.contains(option) else { throw .unknownOption(option) }
            guard let value = remaining.popFirst() else { throw .missingValue(option) }
            options[option] = value
        }
        return options
    }

    private static func designRequest(_ options: [String: String]) throws(UsageError) -> DesignRequest {
        let presetName = options["--preset"] ?? StylePreset.slide.rawValue
        guard let preset = StylePreset.allCases.first(where: {
            $0.rawValue.caseInsensitiveCompare(presetName) == .orderedSame
        }) else {
            throw .unknownPreset(presetName)
        }
        return DesignRequest(preset: preset, text: options["--text"] ?? StylePreset.standardText)
    }

    private static func parseTargets(_ text: String) throws(UsageError) -> Set<ApplyTarget> {
        var targets: Set<ApplyTarget> = []
        for name in text.split(separator: ",").map(String.init) {
            guard let target = ApplyTarget(rawValue: name) else { throw .unknownTarget(name) }
            targets.insert(target)
        }
        return targets
    }

    private static func parseSize(_ text: String) throws(UsageError) -> VideoSize? {
        let parts = text.lowercased().split(separator: "x").compactMap { Int($0) }
        guard parts.count == 2, let size = try? VideoSize(width: parts[0], height: parts[1]) else {
            throw .invalidSize(text)
        }
        return size
    }
}
