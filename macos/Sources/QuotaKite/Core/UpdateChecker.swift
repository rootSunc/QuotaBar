import AppKit

/// Check GitHub for a newer release and notify the user.
final class UpdateChecker {
    static let repository = "rootSunc/QuotaKite"
    /// The newer version, if one is available.
    private(set) var available: String? { didSet { if available != oldValue { onChange() } } }
    var onChange: () -> Void = {}
    var isEnabled = true { didSet { if isEnabled { check() } else { available = nil } } }

    private let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    private var timer: Timer?

    func start(enabled: Bool) {
        let timer = Timer(timeInterval: 6 * 3600, repeats: true) { [weak self] _ in self?.check() }
        timer.tolerance = 600
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        isEnabled = enabled
    }

    private func check() {
        guard isEnabled, let current else { return }
        DispatchQueue.global(qos: .utility).async {
            let response = HTTP.send("https://api.github.com/repos/\(Self.repository)/releases/latest", headers: ["Accept": "application/vnd.github+json"])
            guard response.status == 200, let tag = json(response.body)?["tag_name"] as? String else { return }   // Keep the last result on failure.
            let version = Self.newer(tag, than: current)
            DispatchQueue.main.async { if self.isEnabled { self.available = version } }
        }
    }

    /// Return the newer version if available. Compare components numerically so 0.10 follows 0.9.
    static func newer(_ tag: String, than current: String) -> String? {
        let version = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
        func parts(_ text: String) -> [Int]? {
            let list = text.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
            return list.contains(nil) ? nil : list.compactMap { $0 }
        }
        guard var new = parts(version), var old = parts(current) else { return nil }
        while new.count < old.count { new.append(0) }
        while old.count < new.count { old.append(0) }
        return old.lexicographicallyPrecedes(new) ? version : nil
    }

    /// Construct the URL from the known repository and version.
    func openReleasePage() {
        guard let available, let url = URL(string: "https://github.com/\(Self.repository)/releases/tag/v\(available)") else { return }
        NSWorkspace.shared.open(url)
    }
}
