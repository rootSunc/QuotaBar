import Foundation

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
