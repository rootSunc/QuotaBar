using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;

namespace QuotaKite;

/// 只读其他工具的数据库。用 Windows 自带的 winsqlite3.dll，不需要附带 SQLite
public static class SQLite
{
    private const string Library = "winsqlite3";
    static SQLite() => NativeLibrary.SetDllImportResolver(Assembly.GetExecutingAssembly(), (name, _, _) =>
        name == Library && !OperatingSystem.IsWindows() && NativeLibrary.TryLoad(OperatingSystem.IsMacOS() ? "/usr/lib/libsqlite3.dylib" : "libsqlite3.so.0", out var handle) ? handle : 0);

    // winsqlite3.dll 用 stdcall；x64 和 ARM64 只有一种约定
    [DllImport(Library)] private static extern int sqlite3_open_v2(byte[] path, out nint database, int flags, nint vfs);
    [DllImport(Library)] private static extern int sqlite3_close(nint database);
    [DllImport(Library)] private static extern int sqlite3_busy_timeout(nint database, int milliseconds);
    [DllImport(Library)] private static extern int sqlite3_prepare_v2(nint database, byte[] query, int length, out nint statement, nint tail);
    [DllImport(Library)] private static extern int sqlite3_step(nint statement);
    [DllImport(Library)] private static extern int sqlite3_finalize(nint statement);
    [DllImport(Library)] private static extern nint sqlite3_column_blob(nint statement, int column);
    [DllImport(Library)] private static extern int sqlite3_column_bytes(nint statement, int column);

    /// 每行第一列的内容；null 表示文件或表不存在、无法读取
    public static List<string>? Values(string path, string query)
    {
        const int readOnly = 1, row = 100, done = 101;
        if (!File.Exists(path)) return null;
        nint database = 0, statement = 0;
        try
        {
            if (sqlite3_open_v2(Encoding.UTF8.GetBytes(path + "\0"), out database, readOnly, 0) != 0) return null;
            sqlite3_busy_timeout(database, 250);
            if (sqlite3_prepare_v2(database, Encoding.UTF8.GetBytes(query + "\0"), -1, out statement, 0) != 0) return null;
            var rows = new List<string>();
            while (true)
            {
                var step = sqlite3_step(statement);
                if (step == done) return rows;
                if (step != row) return null;
                var bytes = sqlite3_column_blob(statement, 0);
                if (bytes != 0) rows.Add(Marshal.PtrToStringUTF8(bytes, sqlite3_column_bytes(statement, 0)));
            }
        }
        catch (DllNotFoundException) { return null; }
        finally
        {
            if (statement != 0) sqlite3_finalize(statement);
            if (database != 0) sqlite3_close(database);
        }
    }

    public static string? First(string path, string query) => Values(path, query)?.FirstOrDefault();
}
