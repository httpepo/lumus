import Foundation
import LumusCore
import UniformTypeIdentifiers

enum ShaderFileError: Error {
    case notChosen(String)
    case unreadable(String)

    var reason: String {
        switch self {
        case let .notChosen(reason), let .unreadable(reason): reason
        }
    }
}

struct ShaderFile {
    static let contentType = UTType(filenameExtension: "metal") ?? .sourceCode
    static let unreadableTitle = String(localized: "Não foi possível ler o arquivo .metal")

    let animation: CustomAnimation

    init(importing choice: Result<URL, any Error>) throws(ShaderFileError) {
        let url: URL
        switch choice {
        case let .success(chosen): url = chosen
        case let .failure(error): throw .notChosen(error.localizedDescription)
        }
        let isAccessingScopedFile = url.startAccessingSecurityScopedResource()
        defer {
            if isAccessingScopedFile {
                url.stopAccessingSecurityScopedResource()
            }
        }
        do {
            let source = try String(contentsOf: url, encoding: .utf8)
            animation = CustomAnimation(name: url.deletingPathExtension().lastPathComponent, source: source)
        } catch {
            throw .unreadable(error.localizedDescription)
        }
    }
}
