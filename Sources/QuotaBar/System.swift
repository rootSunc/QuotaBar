import Foundation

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

enum Tool {
    /// 查找官方 CLI；从访达启动时没有用户的 PATH
    static func find(_ name: String) -> String? {
        [Paths.home + "/.local/bin/", "/opt/homebrew/bin/", "/usr/local/bin/", "/usr/bin/"]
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

enum HTTP {
    struct Response { var status: Int; var body: Data?; var retryAfter: TimeInterval? }

    /// 同步请求，只能在后台队列调用。不留 cookie 和缓存，也不跟随重定向，以免把凭证带到别的域名。
    static func send(_ url: String, method: String = "GET", headers: [String: String], body: Data? = nil) -> Response {
        final class NoRedirect: NSObject, URLSessionTaskDelegate {
            func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                            newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) { completionHandler(nil) }
        }
        var request = URLRequest(url: URL(string: url)!, timeoutInterval: 15)
        request.httpMethod = method
        request.httpBody = body
        request.httpShouldHandleCookies = false
        headers.forEach { request.setValue($1, forHTTPHeaderField: $0) }

        let session = URLSession(configuration: .ephemeral, delegate: NoRedirect(), delegateQueue: nil)
        let done = DispatchSemaphore(value: 0)
        var result = Response(status: -1)
        session.dataTask(with: request) { data, response, _ in
            if let http = response as? HTTPURLResponse {
                result = Response(status: http.statusCode, body: data, retryAfter: number(http.value(forHTTPHeaderField: "Retry-After")))
            }
            done.signal()
        }.resume()
        done.wait()
        session.finishTasksAndInvalidate()
        return result
    }

    static func failure(_ response: Response) -> FetchResult {
        switch response.status {
        case -1: .failed(.offline)
        case 401, 403: .failed(.signedOut)
        case 429: .failed(.tooFrequent, retryAfter: response.retryAfter ?? 900)
        default: .failed(.status(response.status))
        }
    }
}
