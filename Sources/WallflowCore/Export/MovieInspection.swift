import Foundation

public enum MovieInspectionError: Error, Equatable, Sendable {
    case unreadable(String)
    case missingMovieBox
}

public struct MovieInspection: Sendable, Equatable {
    private static let boxHeaderLength = 8
    private static let extendedSizeMarker: UInt64 = 1
    private static let extendedHeaderLength = 16
    private static let sampleCountOffsetAfterType = 8

    public let hasTemporalLayerGroups: Bool
    public let isHEVC: Bool
    public let frameCount: Int

    public init(url: URL) throws(MovieInspectionError) {
        let movieBox = try Self.movieBox(at: url)
        hasTemporalLayerGroups = movieBox.contains(fourCC: "tscl") && movieBox.contains(fourCC: "tsas")
        isHEVC = movieBox.contains(fourCC: "hvc1") || movieBox.contains(fourCC: "hev1")
        frameCount = movieBox.sampleCount() ?? 0
    }

    private static func movieBox(at url: URL) throws(MovieInspectionError) -> Data {
        do {
            let handle = try FileHandle(forReadingFrom: url)
            defer { try? handle.close() }
            let fileLength = try handle.seekToEnd()
            var offset: UInt64 = 0
            while offset + UInt64(boxHeaderLength) <= fileLength {
                try handle.seek(toOffset: offset)
                let header = try handle.read(upToCount: extendedHeaderLength) ?? Data()
                guard header.count >= boxHeaderLength else { break }
                let declaredSize = UInt64(header.bigEndianUInt32(at: 0))
                let type = String(bytes: header[4 ..< 8], encoding: .ascii) ?? ""
                let boxSize = switch declaredSize {
                case 0: fileLength - offset
                case extendedSizeMarker: header.count >= extendedHeaderLength ? header.bigEndianUInt64(at: 8) : 0
                default: declaredSize
                }
                guard boxSize >= UInt64(boxHeaderLength) else { break }
                if type == "moov" {
                    try handle.seek(toOffset: offset)
                    return try handle.read(upToCount: Int(boxSize)) ?? Data()
                }
                offset += boxSize
            }
        } catch {
            throw .unreadable(error.localizedDescription)
        }
        throw .missingMovieBox
    }
}

private extension Data {
    func bigEndianUInt32(at index: Int) -> UInt32 {
        self[startIndex + index ..< startIndex + index + 4].reduce(0) { $0 << 8 | UInt32($1) }
    }

    func bigEndianUInt64(at index: Int) -> UInt64 {
        self[startIndex + index ..< startIndex + index + 8].reduce(0) { $0 << 8 | UInt64($1) }
    }

    func contains(fourCC: String) -> Bool {
        range(of: Data(fourCC.utf8)) != nil
    }

    func sampleCount() -> Int? {
        guard let range = range(of: Data("stsz".utf8)) else { return nil }
        let countIndex = range.upperBound - startIndex + 8
        guard countIndex + 4 <= count else { return nil }
        return Int(bigEndianUInt32(at: countIndex))
    }
}
