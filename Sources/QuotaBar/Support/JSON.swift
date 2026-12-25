import Foundation

typealias JSON = [String: Any]

func json(_ data: Data?) -> JSON? {
    data.flatMap { try? JSONSerialization.jsonObject(with: $0) as? JSON }
}

func number(_ value: Any?) -> Double? {
    (value as? NSNumber)?.doubleValue ?? (value as? String).flatMap(Double.init)
}

private let iso: ISO8601DateFormatter = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    return formatter
}()

/// ISO 8601，小数秒位数不限
func isoDate(_ value: Any?) -> Date? {
    guard var text = value as? String else { return nil }
    if let dot = text.firstIndex(of: "."), let end = text[dot...].firstIndex(where: { "Z+-".contains($0) }) {
        text.removeSubrange(dot..<end)
    }
    return iso.date(from: text)
}

func epochDate(_ value: Any?) -> Date? {
    number(value).map { Date(timeIntervalSince1970: $0) }
}

/// JWT 的声明部分。只用来识别账户，不校验签名。
func jwtClaims(_ token: String) -> JSON? {
    let parts = token.split(separator: ".")
    guard parts.count == 3 else { return nil }
    var body = parts[1].replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
    while body.count % 4 != 0 { body += "=" }
    return json(Data(base64Encoded: body))
}
