import Darwin
import Foundation

public enum AppLocationError: Error, Equatable, Sendable {
    case volumeUnreadable(String)
}

public enum AppLocation: Equatable, Sendable {
    case writable
    case readOnlyVolume

    public init(bundleURL: URL) throws(AppLocationError) {
        var volume = statfs()
        guard statfs(bundleURL.path(percentEncoded: false), &volume) == 0 else {
            throw .volumeUnreadable(String(cString: strerror(errno)))
        }
        self = volume.f_flags & UInt32(MNT_RDONLY) == 0 ? .writable : .readOnlyVolume
    }
}
