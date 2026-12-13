import Foundation

public extension AvailableUpdate {
    func download(progress: @escaping @Sendable (Double) -> Void) async throws(UpdateError) -> DownloadedUpdate {
        let folder = try PrivateFolder.make()
        let image = folder.appending(path: version.imageName)
        do throws(UpdateError) {
            try await ImageDownload(source: downloadURL, destination: image).run(progress: progress)
        } catch {
            try? FileManager.default.removeItem(at: folder)
            throw error
        }
        return DownloadedUpdate(version: version, image: image, folder: folder)
    }
}

enum PrivateFolder {
    private static let prefix = "lumus-update-"
    private static let ownerOnly = 0o700

    static func make() throws(UpdateError) -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(path: prefix + UUID().uuidString)
        do {
            try create(folder)
        } catch {
            throw .download(error.localizedDescription)
        }
        return folder
    }

    static func create(_ folder: URL) throws {
        try FileManager.default.createDirectory(
            at: folder,
            withIntermediateDirectories: false,
            attributes: [.posixPermissions: ownerOnly],
        )
    }
}

private struct ImageDownload {
    private enum Limits {
        static let idleTimeout: TimeInterval = 30
        static let totalTimeout: TimeInterval = 600
        static let successStatus = 200
        static let maximumBytes: Int64 = 512 * 1024 * 1024
        static let chunkBytes = 64 * 1024
        static let ownerReadWrite = 0o600
    }

    let source: URL
    let destination: URL

    private static var configuration: URLSessionConfiguration {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = Limits.idleTimeout
        configuration.timeoutIntervalForResource = Limits.totalTimeout
        configuration.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        configuration.urlCache = nil
        configuration.httpShouldSetCookies = false
        return configuration
    }

    func run(progress: (Double) -> Void) async throws(UpdateError) {
        let session = URLSession(configuration: Self.configuration)
        defer { session.finishTasksAndInvalidate() }
        let (bytes, response) = try await open(in: session)
        let expectedBytes = try Self.expectedBytes(of: response)
        let file = try createFile()
        defer { try? file.close() }
        try await copy(bytes, to: file, expecting: expectedBytes, progress: progress)
    }

    private func open(in session: URLSession) async throws(UpdateError) -> (URLSession.AsyncBytes, URLResponse) {
        do {
            return try await session.bytes(for: URLRequest(url: source))
        } catch {
            throw .download(error.localizedDescription)
        }
    }

    private static func expectedBytes(of response: URLResponse) throws(UpdateError) -> Int64 {
        guard let response = response as? HTTPURLResponse else {
            throw .download(URLError(.badServerResponse).localizedDescription)
        }
        guard response.statusCode == Limits.successStatus else { throw .download("HTTP \(response.statusCode)") }
        guard response.expectedContentLength <= Limits.maximumBytes else {
            throw .download("the disk image has \(response.expectedContentLength) bytes")
        }
        return response.expectedContentLength
    }

    private func createFile() throws(UpdateError) -> FileHandle {
        let path = destination.path(percentEncoded: false)
        let attributes: [FileAttributeKey: Any] = [.posixPermissions: Limits.ownerReadWrite]
        guard FileManager.default.createFile(atPath: path, contents: nil, attributes: attributes) else {
            throw .download("cannot create \(destination.lastPathComponent)")
        }
        do {
            return try FileHandle(forWritingTo: destination)
        } catch {
            throw .download(error.localizedDescription)
        }
    }

    private func copy(
        _ bytes: URLSession.AsyncBytes,
        to file: FileHandle,
        expecting expectedBytes: Int64,
        progress: (Double) -> Void,
    ) async throws(UpdateError) {
        var chunk = DownloadChunk(file: file, expectedBytes: expectedBytes)
        do {
            for try await byte in bytes {
                try chunk.append(byte, progress: progress)
            }
        } catch let error as UpdateError {
            throw error
        } catch {
            throw .download(error.localizedDescription)
        }
        try chunk.flush(progress: progress)
    }

    private struct DownloadChunk {
        let file: FileHandle
        let expectedBytes: Int64
        private var buffer = Data(capacity: Limits.chunkBytes)
        private var writtenBytes: Int64 = 0

        init(file: FileHandle, expectedBytes: Int64) {
            self.file = file
            self.expectedBytes = expectedBytes
        }

        mutating func append(_ byte: UInt8, progress: (Double) -> Void) throws(UpdateError) {
            buffer.append(byte)
            guard buffer.count == Limits.chunkBytes else { return }
            try flush(progress: progress)
        }

        mutating func flush(progress: (Double) -> Void) throws(UpdateError) {
            guard !Task.isCancelled else { throw .download(CancellationError().localizedDescription) }
            writtenBytes += Int64(buffer.count)
            guard writtenBytes <= Limits.maximumBytes else { throw .download("the disk image is too large") }
            do {
                try file.write(contentsOf: buffer)
            } catch {
                throw .download(error.localizedDescription)
            }
            buffer.removeAll(keepingCapacity: true)
            if expectedBytes > 0 {
                progress(min(1, Double(writtenBytes) / Double(expectedBytes)))
            }
        }
    }
}
