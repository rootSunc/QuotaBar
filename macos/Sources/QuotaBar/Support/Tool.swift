import Foundation

/// 运行官方 CLI
enum Tool {
    /// 查找官方 CLI；从访达启动时没有用户的 PATH
    static func find(_ name: String) -> String? {
        ([".local", ".grok", ".amp"].map { Paths.home + "/\($0)/bin/" } + ["/opt/homebrew/bin/", "/usr/local/bin/", "/usr/bin/"])
            .map { $0 + name }.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    /// 子进程只拿到必需的环境变量，避免带入启动者的配置
    static func environment(_ extra: [String: String], for executable: String) -> [String: String] {
        let own = ProcessInfo.processInfo.environment
        var env = ["HOME": Paths.home, "LANG": "en_US.UTF-8",
                   "PATH": (executable as NSString).deletingLastPathComponent + ":/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"]
        for name in ["USER", "LOGNAME", "TMPDIR"] { env[name] = own[name] }
        return env.merging(extra) { $1 }
    }

    /// 运行并返回标准输出。
    /// `input` 不为空时写入标准输入；`until` 在某一行上返回 true 时提前结束。
    static func run(_ executable: String, _ arguments: [String], env: [String: String] = [:], input: String? = nil,
                    timeout: TimeInterval, until: ((Data) -> Bool)? = nil) -> (status: Int32, output: Data)? {
        let process = Process(), output = Pipe(), stdin = Pipe()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.environment = environment(env, for: executable)
        process.currentDirectoryURL = FileManager.default.temporaryDirectory
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        process.standardInput = input == nil ? FileHandle.nullDevice : stdin
        do { try process.run() } catch { return nil }

        let kill = DispatchWorkItem { [pid = process.processIdentifier] in
            guard process.isRunning else { return }
            process.terminate()
            DispatchQueue.global().asyncAfter(deadline: .now() + 2) { if process.isRunning { Foundation.kill(pid, SIGKILL) } }
        }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: kill)
        defer { kill.cancel() }

        if let input { try? stdin.fileHandleForWriting.write(contentsOf: Data(input.utf8)) }
        if input != nil, until == nil { try? stdin.fileHandleForWriting.close() }
        var data = Data()
        while true {
            let chunk = output.fileHandleForReading.availableData
            if chunk.isEmpty { break }
            data.append(chunk)
            if let until, until(data) {
                try? stdin.fileHandleForWriting.close()
                process.terminate()
                break
            }
        }
        process.waitUntilExit()
        return (process.terminationStatus, data)
    }
}
