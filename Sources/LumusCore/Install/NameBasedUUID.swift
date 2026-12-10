import CryptoKit
import Foundation

extension UUID {
    private enum NameBased {
        static let version: UInt8 = 0x50
        static let versionMask: UInt8 = 0x0F
        static let variant: UInt8 = 0x80
        static let variantMask: UInt8 = 0x3F
        static let versionByte = 6
        static let variantByte = 8
    }

    init(nameBasedOn name: String, in namespace: UUID) {
        let namespaceBytes = withUnsafeBytes(of: namespace.uuid) { Array($0) }
        var bytes = Array(Insecure.SHA1.hash(data: namespaceBytes + Array(name.utf8)).prefix(MemoryLayout<uuid_t>.size))
        bytes[NameBased.versionByte] = bytes[NameBased.versionByte] & NameBased.versionMask | NameBased.version
        bytes[NameBased.variantByte] = bytes[NameBased.variantByte] & NameBased.variantMask | NameBased.variant
        self = bytes.withUnsafeBytes { UUID(uuid: $0.loadUnaligned(as: uuid_t.self)) }
    }
}
