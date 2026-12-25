import CryptoKit
import Foundation

/// Store API keys in Keychain. Settings contain only the account IDs.
enum KeyStore {
    private static let service = Paths.storageName + "-key", lock = NSLock()
    private static var cache: [String: String] = [:]   // In memory only

    /// Include the provider host in the ID only for services with multiple domains.
    static func id(_ key: String, host: String? = nil) -> String {
        "key-" + SHA256.hash(data: Data(key.utf8)).prefix(6).map { String(format: "%02x", $0) }.joined() + (host.map { "@" + $0 } ?? "")
    }
    static func owns(_ account: Account) -> Bool { account.id.hasPrefix("key-") }
    static func host(_ account: Account) -> String? { account.id.split(separator: "@").dropFirst().first.map(String.init) }
    static func isValid(_ key: String) -> Bool { (8...4096).contains(key.utf8.count) && key.utf8.allSatisfy { $0 > 32 && $0 < 127 && $0 != 34 && $0 != 92 } }

    static func accounts(_ provider: Provider, _ settings: Settings) -> [Account] {
        (settings.keys ?? []).filter { $0.provider == provider }.map { Account(provider: provider, id: $0.id, label: $0.label, home: nil, isCurrent: true) }
    }

    static func read(_ account: Account) -> String? {
        if let key = lock.withLock({ cache[account.key] }) { return key }
        guard let result = Tool.run("/usr/bin/security", ["find-generic-password", "-s", service, "-a", account.key, "-w"], timeout: 60), result.status == 0,
              let key = String(data: result.output, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines), !key.isEmpty else { return nil }
        lock.withLock { cache[account.key] = key }
        return key
    }

    /// 命令经标准输入传给 security，密钥不出现在进程参数里
    static func save(_ key: String, _ account: Account) -> Bool {
        guard isValid(key) else { return false }
        let command = "add-generic-password -U -s \(service) -a \"\(account.key)\" -w \"\(key)\"\n"
        guard Tool.run("/usr/bin/security", ["-i"], input: command, timeout: 60)?.status == 0 else { return false }
        lock.withLock { cache[account.key] = nil }
        return read(account) == key
    }

    static func delete(_ account: Account) {
        lock.withLock { cache[account.key] = nil }
        _ = Tool.run("/usr/bin/security", ["delete-generic-password", "-s", service, "-a", account.key], timeout: 60)
    }
}
