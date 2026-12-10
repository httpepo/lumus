import Foundation

public struct ShaderDiagnostic: Sendable, Hashable {
    static let missingAnimationMessage = String(localized: "Defina a função float3 animation(LumusInput in)")

    public let line: Int?
    public let column: Int?
    public let message: String

    public init(line: Int?, column: Int?, message: String) {
        self.line = line
        self.column = column
        self.message = message
    }

    static func diagnostics(fromCompilerLog log: String) -> [ShaderDiagnostic] {
        let errors = log.split(whereSeparator: \.isNewline).compactMap { CompilerError(String($0)) }
        guard !errors.isEmpty else {
            let message = log.trimmingCharacters(in: .whitespacesAndNewlines)
            return [ShaderDiagnostic(line: nil, column: nil, message: message)]
        }
        return errors.map(\.diagnostic).reduce(into: []) { unique, diagnostic in
            if !unique.contains(diagnostic) {
                unique.append(diagnostic)
            }
        }
    }
}

private struct CompilerError {
    let file: Substring
    let line: Int
    let column: Int
    let message: String

    init?(_ text: String) {
        let pattern = /(?<file>[\w.\-]+):(?<line>\d+):(?<column>\d+): error: (?<message>.*)/
        guard
            let match = text.wholeMatch(of: pattern),
            let line = Int(match.output.line),
            let column = Int(match.output.column)
        else { return nil }
        file = match.output.file
        self.line = line
        self.column = column
        message = String(match.output.message)
    }

    var diagnostic: ShaderDiagnostic {
        switch file {
        case ShaderProgram.animationFileName:
            ShaderDiagnostic(line: line, column: column, message: message)
        case ShaderProgram.kernelFileName where line == ShaderProgram.animationCallLine:
            ShaderDiagnostic(line: nil, column: nil, message: ShaderDiagnostic.missingAnimationMessage)
        default:
            ShaderDiagnostic(line: nil, column: nil, message: message)
        }
    }
}
