import AppKit
import Security

enum UpdateInstaller {
    enum Failure: Error { case download, invalidPackage, replacement, launch }

    static func install(_ release: UpdateChecker.Release) async throws {
        let app = Bundle.main.bundleURL
        guard let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
              UpdateChecker.newer(release.tag, than: current) != nil, release.digest != nil else { throw Failure.invalidPackage }

        // Use a separate, credential-free session for GitHub's release asset redirects.
        let config = URLSessionConfiguration.ephemeral
        config.httpShouldSetCookies = false
        config.timeoutIntervalForResource = 300
        let session = URLSession(configuration: config)
        defer { session.finishTasksAndInvalidate() }
        let (file, response) = try await session.download(from: release.download)
        defer { try? FileManager.default.removeItem(at: file) }
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw Failure.download }

        try await replace(app, current: current, version: release.version) { staged in
            try unpack(file, release: release, to: staged)
        } launch: {
            let config = NSWorkspace.OpenConfiguration()
            config.createsNewApplicationInstance = true
            let launched = try await NSWorkspace.shared.openApplication(at: app, configuration: config)
            guard launched.processIdentifier != getpid(), !launched.isTerminated else { throw Failure.launch }
        }
    }

    static func unpack(_ image: URL, release: UpdateChecker.Release, to staged: URL) throws {
        let fm = FileManager.default
        let folder = staged.deletingLastPathComponent()
        let mount = folder.appendingPathComponent("mount")
        let disk = folder.appendingPathComponent(UpdateChecker.Release.asset)
        try fm.moveItem(at: image, to: disk)
        guard release.verifies(try Data(contentsOf: disk, options: .mappedIfSafe)) else { throw Failure.invalidPackage }
        let options = ["attach", "-readonly", "-nobrowse", "-noautoopen", "-mountpoint", mount.path, disk.path]
        guard Tool.run("/usr/bin/hdiutil", options, timeout: 60)?.status == 0 else { throw Failure.invalidPackage }
        defer { _ = Tool.run("/usr/bin/hdiutil", ["detach", mount.path], timeout: 30) }
        try fm.copyItem(at: mount.appendingPathComponent("QuotaKite.app"), to: staged)
    }

    /// Keep both bundles on the same volume so installation and rollback are atomic.
    static func replace(_ app: URL, current: String, version: String, stage: (URL) throws -> Void,
                        launch: () async throws -> Void) async throws {
        let fm = FileManager.default
        let folder = try fm.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: app, create: true)
        var cleanUp = true
        defer { if cleanUp { try? fm.removeItem(at: folder) } }
        let staged = folder.appendingPathComponent("QuotaKite.app")
        try stage(staged)
        try validate(staged, version: version, replacing: app, current: current)
        guard renamex_np(app.path, staged.path, UInt32(RENAME_SWAP)) == 0 else { throw Failure.replacement }
        do {
            try await launch()
        } catch {
            // If rollback itself fails, preserve the original bundle in the staging directory.
            cleanUp = renamex_np(app.path, staged.path, UInt32(RENAME_SWAP)) == 0
            throw error
        }
    }

    static func validate(_ staged: URL, version: String, replacing app: URL, current: String) throws {
        func code(_ url: URL, _ expected: String) throws -> SecStaticCode {
            let data = try Data(contentsOf: url.appendingPathComponent("Contents/Info.plist"))
            var code: SecStaticCode?
            guard try url.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink == false,
                  let info = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
                  info["CFBundleIdentifier"] as? String == "local.quotakite",
                  info["CFBundleShortVersionString"] as? String == expected,
                  info["CFBundleExecutable"] as? String == "QuotaKite",
                  SecStaticCodeCreateWithPath(url as CFURL, [], &code) == errSecSuccess, let code else { throw Failure.invalidPackage }
            return code
        }
        let old = try code(app, current), new = try code(staged, version)
        var info: CFDictionary?, requirement: SecRequirement?
        guard SecCodeCopySigningInformation(old, [], &info) == errSecSuccess,
              let flags = (info as? [String: Any])?[kSecCodeInfoFlags as String] as? UInt32 else { throw Failure.invalidPackage }
        // Ad hoc signatures change with every build. Preserve the signer for Developer ID builds.
        if !SecCodeSignatureFlags(rawValue: flags).contains(.adhoc) {
            guard SecCodeCopyDesignatedRequirement(old, [], &requirement) == errSecSuccess, requirement != nil else { throw Failure.invalidPackage }
        }
        let checks = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSStrictValidate | kSecCSCheckNestedCode)
        guard SecStaticCodeCheckValidity(new, checks, requirement) == errSecSuccess else { throw Failure.invalidPackage }
    }
}
