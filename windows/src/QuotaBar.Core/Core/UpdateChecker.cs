namespace QuotaBar;

/// 查询 GitHub 上的最新版本。只提示，不自动下载或安装。
public static class UpdateChecker
{
    private const string Repository = "rootSunc/QuotaBar";

    /// 比 current 新的版本号；null 表示已是最新，或没有查到
    public static string? Check(string current)
    {
        var response = Http.Send($"https://api.github.com/repos/{Repository}/releases/latest", new() { ["Accept"] = "application/vnd.github+json" });
        return response.Status == 200 && Str(Parse(response.Body)?["tag_name"]) is { } tag ? Newer(tag, current) : null;
    }

    /// 逐段按数字比较，0.10 大于 0.9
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

    /// 地址由仓库名和版本号拼成，不使用接口返回的链接
    public static string ReleasePage(string version) => $"https://github.com/{Repository}/releases/tag/v{version}";
}
