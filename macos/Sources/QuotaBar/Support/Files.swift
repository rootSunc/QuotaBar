import Foundation

enum Paths {
    static let home = NSHomeDirectory()
    static let support = home + "/Library/Application Support/QuotaBar"
    /// Claude Code 插件写入实时额度的目录
    static let claudeLive = support + "/claude"
    static func accounts(_ provider: Provider) -> String { support + "/accounts/" + provider.rawValue }
}

/// 写入只有本人可读的文件
func writePrivate(_ data: Data, to path: String) {
    let fm = FileManager.default
    try? fm.createDirectory(atPath: (path as NSString).deletingLastPathComponent, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    let temp = path + ".tmp"
    guard fm.createFile(atPath: temp, contents: data, attributes: [.posixPermissions: 0o600]) else { return }
    if rename(temp, path) != 0 { try? fm.removeItem(atPath: temp) }
}

/// 文件修改时间；比 FileManager 快得多，适合大目录
func modified(_ path: String) -> Date? {
    var info = stat()
    guard stat(path, &info) == 0 else { return nil }
    return Date(timeIntervalSince1970: Double(info.st_mtimespec.tv_sec) + Double(info.st_mtimespec.tv_nsec) / 1e9)
}

/// 解析符号链接；FSEvents 返回的是解析后的路径。
/// 不用 resolvingSymlinksInPath：它会去掉 /private 前缀，与 FSEvents 的路径对不上。
func resolved(_ path: String) -> String {
    guard let real = realpath(path, nil) else { return path }
    defer { free(real) }
    return String(cString: real)
}
