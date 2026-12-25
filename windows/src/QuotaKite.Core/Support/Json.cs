using System.Globalization;
using System.Text;
using System.Text.Json;

namespace QuotaKite;

/// 读取不受我们控制的 JSON：类型不符时返回 null，不抛异常
public static class Json
{
    public static JsonObject? Parse(ReadOnlySpan<byte> data)
    {
        if (data.StartsWith((ReadOnlySpan<byte>)[0xEF, 0xBB, 0xBF])) data = data[3..];
        try { return data.IsEmpty ? null : JsonNode.Parse(data) as JsonObject; }
        catch (JsonException) { return null; }
    }
    public static JsonObject? Parse(string? text) => text == null ? null : Parse(Encoding.UTF8.GetBytes(text));

    public static JsonObject? Obj(JsonNode? node) => node as JsonObject;
    public static IEnumerable<JsonObject> List(JsonNode? node) => (node as JsonArray)?.OfType<JsonObject>() ?? [];
    public static string? Str(JsonNode? node) => node is JsonValue value && value.GetValueKind() == JsonValueKind.String ? value.GetValue<string>() : null;
    public static bool Is(JsonNode? node, bool expected) => node?.GetValueKind() == (expected ? JsonValueKind.True : JsonValueKind.False);

    public static double? Num(JsonNode? node)
    {
        var text = node?.GetValueKind() switch { JsonValueKind.Number => node.ToJsonString(), JsonValueKind.String => Str(node), _ => null };
        return double.TryParse(text, NumberStyles.Float, CultureInfo.InvariantCulture, out var value) && double.IsFinite(value) ? value : null;
    }

    /// ISO 8601，小数秒位数不限
    public static DateTimeOffset? IsoDate(JsonNode? node) => IsoDate(Str(node));
    public static DateTimeOffset? IsoDate(string? text)
    {
        if (text == null) return null;
        var dot = text.IndexOf('.');
        if (dot > 0 && text.IndexOfAny(['Z', '+', '-'], dot) is > 0 and var end) text = text.Remove(dot, end - dot);
        return DateTimeOffset.TryParseExact(text, ["yyyy-MM-dd'T'HH:mm:ssK", "yyyy-MM-dd'T'HH:mm:sszzz"], CultureInfo.InvariantCulture, DateTimeStyles.AssumeUniversal, out var date) ? date.ToUniversalTime() : null;
    }

    public static DateTimeOffset? EpochDate(double? seconds) => seconds is > -62135596800 and < 253402300800 ? DateTimeOffset.UnixEpoch.AddSeconds(seconds.Value) : null;

    /// JWT 的声明部分。只用来识别账户，不校验签名。
    public static JsonObject? JwtClaims(string? token)
    {
        var parts = token?.Split('.');
        if (parts?.Length != 3) return null;
        var body = parts[1].Replace('-', '+').Replace('_', '/');
        try { return Parse(Convert.FromBase64String(body.PadRight((body.Length + 3) / 4 * 4, '='))); }
        catch (FormatException) { return null; }
    }

    public static string? Capitalized(string? text) => text == null ? null : CultureInfo.InvariantCulture.TextInfo.ToTitleCase(text.ToLowerInvariant());
}
