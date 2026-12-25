namespace QuotaKite;

/// Check GitHub for a newer release and notify the user.
public static class UpdateChecker
{
    private const string Repository = "rootSunc/QuotaKite";

    /// The newer version, if one is available.
    public static string? Check(string current)
    {
        var response = Http.Send($"https://api.github.com/repos/{Repository}/releases/latest", new() { ["Accept"] = "application/vnd.github+json" });
        return response.Status == 200 && Str(Parse(response.Body)?["tag_name"]) is { } tag ? Newer(tag, current) : null;
    }

    /// Compare components numerically so 0.10 follows 0.9.
    public static string? Newer(string tag, string current)
    {
        var version = tag.StartsWith('v') ? tag[1..] : tag;
        static int[]? Parts(string text)
        {
            var list = text.Split('.').Select(part => part.Length is > 0 and < 9 && part.All(char.IsAsciiDigit) ? int.Parse(part) : -1).ToArray();
            return list.Contains(-1) ? null : list;
        }
        if (Parts(version) is not { } fresh || Parts(current) is not { } old) return null;
        for (var i = 0; i < Math.Max(fresh.Length, old.Length); i++)
        {
            var difference = fresh.ElementAtOrDefault(i) - old.ElementAtOrDefault(i);
            if (difference != 0) return difference > 0 ? version : null;
        }
        return null;
    }

    /// Construct the URL from the known repository and version.
    public static string ReleasePage(string version) => $"https://github.com/{Repository}/releases/tag/v{version}";
}
