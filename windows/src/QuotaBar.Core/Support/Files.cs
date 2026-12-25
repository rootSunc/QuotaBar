using System.Text.Json;

namespace QuotaBar;

public static class Paths
{
    // 可以替换，测试时指向临时目录
    public static string Home { get; set; } = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);
    public static string Roaming { get; set; } = Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData);
    public static string Local { get; set; } = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);

    public static string Support => Path.Combine(Local, "QuotaBar");
    /// Claude Code 插件写入实时额度的目录
    public static string ClaudeLive => Path.Combine(Support, "claude");
    public static string Accounts(Provider provider) => Path.Combine(Support, "accounts", provider.ToString().ToLowerInvariant());
    public static string InHome(params string[] parts) => Path.Combine([Home, .. parts]);
}

public static class Files
{
    /// 读取可能正被其他程序写入的文件；不存在或读不了时返回空
    public static byte[] Read(string path)
    {
        try
        {
            using var file = Open(path);
            using var memory = new MemoryStream();
            file.CopyTo(memory);
            return memory.ToArray();
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException) { return []; }
    }
    public static FileStream Open(string path) => new(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete);

    public static JsonObject? ReadJson(string path) => Parse(Read(path));

    public static DateTimeOffset? Modified(string path)
    {
        var info = new FileInfo(path);
        return info.Exists ? new DateTimeOffset(info.LastWriteTimeUtc) : null;
    }

    public static T? Load<T>(string path) where T : class
    {
        try { return Read(path) is { Length: > 0 } data ? JsonSerializer.Deserialize<T>(data) : null; }
        catch (JsonException) { return null; }
    }

    /// 先写临时文件再替换，断电也不会留下写了一半的文件。%LOCALAPPDATA% 默认只有本人可读
    public static void Save<T>(string path, T value)
    {
        try
        {
            Directory.CreateDirectory(Path.GetDirectoryName(path)!);
            File.WriteAllBytes(path + ".tmp", JsonSerializer.SerializeToUtf8Bytes(value));
            File.Move(path + ".tmp", path, overwrite: true);
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException) { }
    }
}
