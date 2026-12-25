using System.Text.Json;

namespace QuotaKite;

public static class Paths
{
    // Tests redirect these paths to a temporary directory.
    public static string Home { get; set; } = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);
    public static string Roaming { get; set; } = Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData);
    private static string local = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
    private static string? storageName;
    public static string Local
    {
        get => local;
        set { local = value; storageName = null; }
    }

    // Keep existing sign-ins at their original paths. Ignore unrelated apps with a similar name.
    public static string StorageName => storageName ??= ResolveStorageName(Local);
    public static string ResolveStorageName(string root)
    {
        if (File.Exists(Path.Combine(root, "QuotaKite", "settings.json"))) return "QuotaKite";
        var old = Files.ReadJson(Path.Combine(root, "QuotaBar", "settings.json"));
        return old?["Tray"] is JsonObject && old["Cursor"] is JsonArray && old["Seen"] is JsonObject
            && old["Names"] is JsonObject && old["Hidden"] is JsonArray ? "QuotaBar" : "QuotaKite";
    }

    public static string Support => Path.Combine(Local, StorageName);
    // The bundled plugin writes here independently of the app's account directory.
    public static string ClaudeLive => Path.Combine(Local, "QuotaKite", "claude");
    public static string Accounts(Provider provider) => Path.Combine(Support, "accounts", provider.ToString().ToLowerInvariant());
    public static string InHome(params string[] parts) => Path.Combine([Home, .. parts]);
}

public static class Files
{
    /// Allow concurrent writers and return an empty array if the file is unavailable.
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
