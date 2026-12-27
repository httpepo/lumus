import Foundation
@testable import LumusCore
import Testing

struct ControlCommandTests {
    @Test func `export defaults to the sky preset, video and stills`() throws {
        let command = try ControlCommand.parse(["export"])

        #expect(command == .export(ExportRequest(
            design: .preset(.sky, text: StylePreset.standardText),
            size: nil,
            folder: URL(filePath: "lumus-export"),
            contents: .videoAndStills,
        )))
    }

    @Test func `export reads a design file and writes only the stills`() throws {
        let command = try ControlCommand.parse([
            "export", "--design", "saved.json", "--still-only", "--size", "1920x1080", "--out", "stills",
        ])

        #expect(try command == .export(ExportRequest(
            design: .file(URL(filePath: "saved.json")),
            size: VideoSize(width: 1920, height: 1080),
            folder: URL(filePath: "stills"),
            contents: .stillsOnly,
        )))
    }

    @Test func `still only is a flag without a value`() throws {
        let command = try ControlCommand.parse(["export", "--still-only"])

        guard case let .export(request) = command else {
            Issue.record("expected an export, got \(command)")
            return
        }
        #expect(request.contents == .stillsOnly)
    }

    @Test func `apply reads a design file`() throws {
        let command = try ControlCommand.parse(["apply", "--design", "saved.json", "--targets", "desktop"])

        #expect(command == .apply(.file(URL(filePath: "saved.json")), targets: [.desktop]))
    }

    @Test func `apply keeps the preset and text options`() throws {
        let command = try ControlCommand.parse(["apply", "--preset", "Night", "--text", "Olá"])

        #expect(command == .apply(.preset(.night, text: "Olá"), targets: [.desktop, .lockScreen]))
    }

    @Test func `the sky preset is named sky on the command line`() throws {
        let command = try ControlCommand.parse(["apply", "--preset", "sky"])

        #expect(command == .apply(.preset(.sky, text: StylePreset.standardText), targets: [.desktop, .lockScreen]))
    }

    @Test(arguments: [["--preset", "night"], ["--text", "Olá"]])
    func `a design file excludes the preset and the text`(conflicting: [String]) {
        #expect(throws: ControlUsageError.designWithPreset) {
            try ControlCommand.parse(["export", "--design", "saved.json"] + conflicting)
        }
    }

    @Test func `apply has no still only flag`() {
        #expect(throws: ControlUsageError.unknownOption("--still-only")) {
            try ControlCommand.parse(["apply", "--still-only"])
        }
    }

    @Test func `the design option needs a file`() {
        #expect(throws: ControlUsageError.missingValue("--design")) {
            try ControlCommand.parse(["export", "--design"])
        }
    }

    @Test func `rejects an unknown preset, size and target`() {
        #expect(throws: ControlUsageError.unknownPreset("dusk")) {
            try ControlCommand.parse(["export", "--preset", "dusk"])
        }
        #expect(throws: ControlUsageError.invalidSize("big")) {
            try ControlCommand.parse(["export", "--size", "big"])
        }
        #expect(throws: ControlUsageError.unknownTarget("tv")) {
            try ControlCommand.parse(["apply", "--targets", "desktop,tv"])
        }
    }

    @Test func `parses the commands without options`() throws {
        #expect(try ControlCommand.parse(["status"]) == .status)
        #expect(try ControlCommand.parse(["repair-agent"]) == .repairAgent)
        #expect(try ControlCommand.parse(["animation"]) == .animation)
        #expect(try ControlCommand.parse(["stop"]) == .stop)
        #expect(try ControlCommand.parse(["start"]) == .start)
        #expect(throws: ControlUsageError.unknownCommand(nil)) {
            try ControlCommand.parse([])
        }
    }

    @Test func `parses quit and rejects options after it`() throws {
        #expect(try ControlCommand.parse(["quit"]) == .quit)
        #expect(throws: ControlUsageError.unknownOption("--force")) {
            try ControlCommand.parse(["quit", "--force"])
        }
    }

    @Test(arguments: InterfaceLanguage.allCases)
    func `parses the language to reopen Lumus in`(language: InterfaceLanguage) throws {
        #expect(try ControlCommand.parse(["language", language.rawValue]) == .language(language))
    }

    @Test func `the language command needs a language`() {
        #expect(throws: ControlUsageError.missingLanguage) {
            try ControlCommand.parse(["language"])
        }
    }

    @Test func `rejects an unknown language and options after the language`() {
        #expect(throws: ControlUsageError.unknownLanguage("fr")) {
            try ControlCommand.parse(["language", "fr"])
        }
        #expect(throws: ControlUsageError.unknownOption("--now")) {
            try ControlCommand.parse(["language", "en", "--now"])
        }
    }

    @Test(arguments: [ControlUsageError.missingLanguage, .unknownLanguage("fr")])
    func `a language error lists the three languages`(error: ControlUsageError) {
        let detail = error.description.split(separator: "\n").first.map(String.init) ?? ""

        #expect(detail.contains("system, en, pt-BR"))
    }

    @Test func `the usage text lists the language command`() {
        #expect(ControlUsageError.unknownCommand(nil).description.contains("lumusctl language system|en|pt-BR"))
    }

    @Test func `the usage text lists quit`() {
        #expect(ControlUsageError.unknownCommand(nil).description.contains("lumusctl quit"))
    }

    @Test func `the usage text explains the design file and the still only flag`() {
        let usage = ControlUsageError.unknownCommand("help").description

        #expect(usage.contains("lumusctl export [--preset NAME] [--text TEXT] [--design FILE]"))
        #expect(usage.contains("[--still-only]"))
        #expect(usage.contains("lumusctl apply [--preset NAME] [--text TEXT] [--design FILE]"))
    }

    @Test func `a preset source builds the preset design with the text`() throws {
        let wallpaper = try DesignSource.preset(.mint, text: "Hi").load()

        #expect(wallpaper.name == StylePreset.mint.displayName)
        #expect(wallpaper.design.palette == StylePreset.mint.palette)
        #expect(wallpaper.design.firstText?.text == "Hi")
    }
}
