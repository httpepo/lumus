import Foundation
import Security

public struct UpdateTrust: Sendable, Equatable {
    let imageRequirement: String
    let appRequirement: String
    let bundleIdentifier: String

    init(imageRequirement: String, appRequirement: String, bundleIdentifier: String) {
        self.imageRequirement = imageRequirement
        self.appRequirement = appRequirement
        self.bundleIdentifier = bundleIdentifier
    }

    init(team: String, appRequirement: String, bundleIdentifier: String) {
        self.init(
            imageRequirement: "anchor apple generic and certificate leaf[subject.OU] = \"\(team)\"",
            appRequirement: appRequirement,
            bundleIdentifier: bundleIdentifier,
        )
    }

    public static func ofRunningApp() throws(UpdateError) -> UpdateTrust {
        let signature: SigningIdentity
        do throws(SignatureRejection) {
            signature = try SigningIdentity.ofRunningCode()
        } catch {
            throw .imageVerification(error.reason)
        }
        guard let team = signature.team, team.wholeMatch(of: /[A-Z0-9]+/) != nil else {
            throw .imageVerification("this build is not signed with a Developer ID team")
        }
        guard let bundleIdentifier = Bundle.main.bundleIdentifier else {
            throw .imageVerification("this build has no bundle identifier")
        }
        return UpdateTrust(
            team: team,
            appRequirement: signature.designatedRequirement,
            bundleIdentifier: bundleIdentifier,
        )
    }

    func verifyImage(_ image: URL) throws(UpdateError) {
        do throws(SignatureRejection) {
            try CodeSignature.validate(image, requirement: imageRequirement, flags: [])
        } catch {
            throw .imageVerification(error.reason)
        }
    }

    func verifyApp(_ app: URL, version: AppVersion) throws(UpdateError) {
        do throws(SignatureRejection) {
            try CodeSignature.validate(app, requirement: appRequirement, flags: CodeSignature.wholeBundle)
        } catch {
            throw .appVerification(.signature(error.reason))
        }
        try BundleIdentity(app: app).confirm(identifier: bundleIdentifier, version: version)
    }
}

struct SignatureRejection: Error {
    let reason: String

    init(_ reason: String) {
        self.reason = reason
    }

    init(status: OSStatus) {
        self.init(SecCopyErrorMessageString(status, nil) as String? ?? "OSStatus \(status)")
    }
}

enum CodeSignature {
    static let wholeBundle = SecCSFlags(
        rawValue: kSecCSCheckAllArchitectures | kSecCSCheckNestedCode | kSecCSStrictValidate,
    )

    static func validate(_ url: URL, requirement text: String, flags: SecCSFlags) throws(SignatureRejection) {
        var code: SecStaticCode?
        try succeed(SecStaticCodeCreateWithPath(url as CFURL, [], &code))
        var requirement: SecRequirement?
        try succeed(SecRequirementCreateWithString(text as CFString, [], &requirement))
        guard let code, let requirement else { throw SignatureRejection("no code or requirement to check") }
        try succeed(SecStaticCodeCheckValidity(code, flags, requirement))
    }

    static func succeed(_ status: OSStatus) throws(SignatureRejection) {
        guard status == errSecSuccess else { throw SignatureRejection(status: status) }
    }
}

private struct SigningIdentity {
    let team: String?
    let designatedRequirement: String

    static func ofRunningCode() throws(SignatureRejection) -> SigningIdentity {
        var running: SecCode?
        try CodeSignature.succeed(SecCodeCopySelf([], &running))
        guard let running else { throw SignatureRejection("no running code") }
        var code: SecStaticCode?
        try CodeSignature.succeed(SecCodeCopyStaticCode(running, [], &code))
        guard let code else { throw SignatureRejection("no code on disk") }
        return try SigningIdentity(code: code)
    }

    private init(code: SecStaticCode) throws(SignatureRejection) {
        var information: CFDictionary?
        try CodeSignature.succeed(
            SecCodeCopySigningInformation(code, SecCSFlags(rawValue: kSecCSSigningInformation), &information),
        )
        var requirement: SecRequirement?
        try CodeSignature.succeed(SecCodeCopyDesignatedRequirement(code, [], &requirement))
        var text: CFString?
        if let requirement {
            try CodeSignature.succeed(SecRequirementCopyString(requirement, [], &text))
        }
        guard let text else { throw SignatureRejection("no designated requirement") }
        team = (information as? [String: Any])?[kSecCodeInfoTeamIdentifier as String] as? String
        designatedRequirement = text as String
    }
}
