import Foundation
@testable import LumusCore
import Testing

struct MenuBarHelperRepairTests {
    private static let helperProgram = "Contents/Library/LoginItems/LumusMenu.app/Contents/MacOS/LumusMenu"
    private let app = URL(filePath: "/Applications/Lumus.app")

    private var program: URL {
        app.appending(path: Self.helperProgram)
    }

    @Test(arguments: [ServiceRegistrationStatus.notRegistered, .notFound])
    func `a menu bar helper without registration gets registered`(registration: ServiceRegistrationStatus) {
        for runningProgram in [nil, program] {
            let repair = MenuBarHelperRepair(registration: registration, runningProgram: runningProgram, app: app)

            #expect(repair == .register)
        }
    }

    @Test func `a registered menu bar helper that is not running gets restarted`() {
        let repair = MenuBarHelperRepair(registration: .enabled, runningProgram: nil, app: app)

        #expect(repair == .restart)
    }

    @Test func `a menu bar helper running from this copy of the app is left alone`() {
        let repair = MenuBarHelperRepair(registration: .enabled, runningProgram: program, app: app)

        #expect(repair == .leave)
    }

    @Test func `a menu bar helper running from another copy of the app gets restarted`() {
        let otherCopy = URL(filePath: "/Users/me/Applications/Lumus.app").appending(path: Self.helperProgram)

        let repair = MenuBarHelperRepair(registration: .enabled, runningProgram: otherCopy, app: app)

        #expect(repair == .restart)
    }

    @Test func `a copy in a folder whose name only starts like this app is another copy`() {
        let lookalike = URL(filePath: "/Applications/Lumus.app copy").appending(path: Self.helperProgram)

        let repair = MenuBarHelperRepair(registration: .enabled, runningProgram: lookalike, app: app)

        #expect(repair == .restart)
    }

    @Test func `a menu bar helper switched off in System Settings stays off`() {
        for runningProgram in [nil, program] {
            let repair = MenuBarHelperRepair(registration: .requiresApproval, runningProgram: runningProgram, app: app)

            #expect(repair == .leave)
        }
    }
}
