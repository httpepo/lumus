import Foundation

public enum UpdateCheckError: Error, Equatable, Sendable {
    case requestFailed(String)
    case unexpectedStatus(Int)
    case unreadableRelease
}

public enum LatestRelease {
    private static let apiAddress = "https://api.github.com/repos/httpepo/lumus/releases/latest"
    private static let requestTimeout: TimeInterval = 10
    private static let successStatus = 200

    private enum Header {
        static let accept = "Accept"
        static let gitHubJSON = "application/vnd.github+json"
        static let apiVersion = "X-GitHub-Api-Version"
        static let pinnedAPIVersion = "2022-11-28"
    }

    public static func fetch() async throws(UpdateCheckError) -> AppVersion {
        let (data, response) = try await send(request())
        guard let response = response as? HTTPURLResponse else {
            throw .requestFailed(URLError(.badServerResponse).localizedDescription)
        }
        guard response.statusCode == successStatus else { throw .unexpectedStatus(response.statusCode) }
        return try version(fromJSON: data)
    }

    static func version(fromJSON data: Data) throws(UpdateCheckError) -> AppVersion {
        guard let release = try? JSONDecoder().decode(GitHubRelease.self, from: data),
              let version = AppVersion(release.tagName)
        else { throw .unreadableRelease }
        return version
    }

    private static func request() throws(UpdateCheckError) -> URLRequest {
        guard let apiURL = URL(string: apiAddress) else { throw .requestFailed(URLError(.badURL).localizedDescription) }
        var request = URLRequest(url: apiURL, timeoutInterval: requestTimeout)
        request.setValue(Header.gitHubJSON, forHTTPHeaderField: Header.accept)
        request.setValue(Header.pinnedAPIVersion, forHTTPHeaderField: Header.apiVersion)
        return request
    }

    private static func send(_ request: URLRequest) async throws(UpdateCheckError) -> (Data, URLResponse) {
        do {
            return try await URLSession.shared.data(for: request)
        } catch {
            throw .requestFailed(error.localizedDescription)
        }
    }
}

private struct GitHubRelease: Decodable {
    let tagName: String

    private enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
    }
}
