using System.Security.Cryptography;
using System.Text.Json.Serialization;

namespace QuotaKite;

public static class UpdateChecker
{
    private const string Repository = "rootSunc/QuotaKite";
    public static readonly TimeSpan Interval = TimeSpan.FromDays(7);

    public static TimeSpan Delay(DateTimeOffset? lastCheck, DateTimeOffset now)
    {
        if (lastCheck == null || lastCheck > now) return TimeSpan.Zero;
        var remaining = Interval - (now - lastCheck.Value);
        return remaining > TimeSpan.Zero ? remaining : TimeSpan.Zero;
    }

    public static Release? Available(Settings settings, string current) =>
        settings.ChecksForUpdates && settings.LatestRelease is { Tag: not null } latest &&
        Newer(latest.Tag, current) != null ? latest : null;

    public sealed record Release(string Tag, string? Digest)
    {
        public const string Asset = "QuotaKite-Setup.exe";
        [JsonIgnore] public string Version => VersionString(Tag);
        [JsonIgnore] public string Page => $"https://github.com/{Repository}/releases/tag/{Tag}";
        [JsonIgnore] public string Download => $"https://github.com/{Repository}/releases/download/{Tag}/{Asset}";

        public bool Verifies(Stream stream) => Digest == "sha256:" + Convert.ToHexStringLower(SHA256.HashData(stream));
    }

    public static Release? Check()
    {
        var response = Http.Send($"https://api.github.com/repos/{Repository}/releases/latest", new() { ["Accept"] = "application/vnd.github+json" });
        return response.Status == 200 ? ParseRelease(Parse(response.Body)) : null;
    }

    public static Release? ParseRelease(JsonObject? json)
    {
        if (Str(json?["tag_name"]) is not { } tag || Parts(VersionString(tag)) == null) return null;
        var asset = List(json?["assets"]).FirstOrDefault(item => Str(item["name"]) == Release.Asset);
        var digest = Str(asset?["digest"])?.ToLowerInvariant();
        var valid = digest is { Length: 71 } && digest.StartsWith("sha256:", StringComparison.Ordinal) && digest[7..].All(char.IsAsciiHexDigit);
        return new(tag, valid ? digest : null);
    }

    private static string VersionString(string tag) => tag.StartsWith('v') ? tag[1..] : tag;

    private static int[]? Parts(string text)
    {
        var list = text.Split('.').Select(part => part.Length is > 0 and < 9 && part.All(char.IsAsciiDigit) ? int.Parse(part) : -1).ToArray();
        return list.Contains(-1) ? null : list;
    }

    /// Compare components numerically so 0.10 follows 0.9. Only numeric tags can form release URLs.
    public static string? Newer(string tag, string current)
    {
        var version = VersionString(tag);
        if (Parts(version) is not { } fresh || Parts(current) is not { } old) return null;
        for (var i = 0; i < Math.Max(fresh.Length, old.Length); i++)
        {
            var difference = fresh.ElementAtOrDefault(i) - old.ElementAtOrDefault(i);
            if (difference != 0) return difference > 0 ? version : null;
        }
        return null;
    }
}
