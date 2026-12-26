import XCTest
@testable import QuotaKite

final class UpdateInstallerTests: XCTestCase {
    func testInstallAndRollBackAfterLaunchFailure() async throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: root) }

        // Check real signatures on disposable bundles without launching an app.
        func bundle(in folder: URL, version: String) throws -> URL {
            let app = folder.appendingPathComponent("QuotaKite.app")
            let bin = app.appendingPathComponent("Contents/MacOS")
            try fm.createDirectory(at: bin, withIntermediateDirectories: true)
            try fm.copyItem(at: URL(fileURLWithPath: "/usr/bin/true"), to: bin.appendingPathComponent("QuotaKite"))
            let info = ["CFBundleIdentifier": "local.quotakite", "CFBundleExecutable": "QuotaKite",
                        "CFBundlePackageType": "APPL", "CFBundleShortVersionString": version]
            try PropertyListEncoder().encode(info).write(to: app.appendingPathComponent("Contents/Info.plist"))
            XCTAssertEqual(Tool.run("/usr/bin/codesign", ["--force", "--sign", "-", app.path], timeout: 15)?.status, 0)
            return app
        }
        let app = try bundle(in: root, version: "0.9.3")
        let next = try bundle(in: root.appendingPathComponent("update"), version: "0.10.0")
        XCTAssertThrowsError(try UpdateInstaller.validate(next, version: "0.11.0", replacing: app, current: "0.9.3"))
        func stage(_ target: URL) throws { try fm.copyItem(at: next, to: target) }
        let plist = app.appendingPathComponent("Contents/Info.plist")
        func version() throws -> String? {
            try PropertyListDecoder().decode([String: String].self, from: Data(contentsOf: plist))["CFBundleShortVersionString"]
        }
        do {
            try await UpdateInstaller.replace(app, current: "0.9.3", version: "0.10.0", stage: stage) {
                XCTAssertEqual(try version(), "0.10.0")
                throw UpdateInstaller.Failure.launch
            }
            XCTFail("Launch failure must be reported")
        } catch UpdateInstaller.Failure.launch { }
        XCTAssertEqual(try version(), "0.9.3")
        try await UpdateInstaller.replace(app, current: "0.9.3", version: "0.10.0", stage: stage) {}
        XCTAssertEqual(try version(), "0.10.0")

        try Data("changed".utf8).write(to: next.appendingPathComponent("Contents/MacOS/QuotaKite"))
        XCTAssertThrowsError(try UpdateInstaller.validate(next, version: "0.10.0", replacing: app, current: "0.10.0"))
    }
}
