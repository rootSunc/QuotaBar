import CryptoKit
import Foundation

enum UpdateChecker {
    static let repository = "rootSunc/QuotaKite"
    static let interval: TimeInterval = 7 * 24 * 3600

    static func delay(since lastCheck: Date?, now: Date) -> TimeInterval {
        guard let lastCheck, lastCheck <= now else { return 0 }
        return max(0, interval - now.timeIntervalSince(lastCheck))
    }

    static func available(in settings: Settings, current: String) -> Release? {
        guard settings.checksForUpdates ?? true, let release = settings.latestRelease,
              newer(release.tag, than: current) != nil else { return nil }
        return release
    }

    struct Release: Codable, Equatable {
        static let asset = "QuotaKite.dmg"
        let tag: String
        let digest: String?

        var version: String { versionString(tag) }
        var page: URL { URL(string: "https://github.com/\(repository)/releases/tag/\(tag)")! }
        var download: URL { URL(string: "https://github.com/\(repository)/releases/download/\(tag)/\(Self.asset)")! }

        func verifies(_ data: Data) -> Bool {
            digest == "sha256:" + SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        }
    }

    static func check() -> Release? {
        let response = HTTP.send("https://api.github.com/repos/\(repository)/releases/latest", headers: ["Accept": "application/vnd.github+json"])
        return response.status == 200 ? parse(json(response.body)) : nil
    }

    static func parse(_ json: JSON?) -> Release? {
        guard let tag = json?["tag_name"] as? String, parts(versionString(tag)) != nil else { return nil }
        let asset = (json?["assets"] as? [JSON])?.first { $0["name"] as? String == Release.asset }
        let digest = (asset?["digest"] as? String)?.lowercased()
        let valid = digest?.wholeMatch(of: #/sha256:[0-9a-f]{64}/#) != nil
        return Release(tag: tag, digest: valid ? digest : nil)
    }

    private static func versionString(_ tag: String) -> String {
        tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
    }

    private static func parts(_ text: String) -> [Int]? {
        let list = text.split(separator: ".", omittingEmptySubsequences: false)
        guard list.allSatisfy({ (1...8).contains($0.utf8.count) && $0.allSatisfy { $0.isASCII && $0.isNumber } }) else { return nil }
        return list.compactMap { Int($0) }
    }

    /// Compare components numerically so 0.10 follows 0.9. Only numeric tags can form release URLs.
    static func newer(_ tag: String, than current: String) -> String? {
        let version = versionString(tag)
        guard var new = parts(version), var old = parts(current) else { return nil }
        while new.count < old.count { new.append(0) }
        while old.count < new.count { old.append(0) }
        return old.lexicographicallyPrecedes(new) ? version : nil
    }
}
