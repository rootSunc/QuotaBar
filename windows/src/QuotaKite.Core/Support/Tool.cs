using System.ComponentModel;
using System.Diagnostics;
using System.Text;

namespace QuotaKite;

/// 运行官方 CLI
public static class Tool
{
    public sealed record Result(int Status, byte[] Output)
    {
        public string Text => Encoding.UTF8.GetString(Output);
    }

    /// 先找官方安装位置，再找 PATH。.exe 优先于 npm 生成的 .cmd
    public static string? Find(string name)
    {
        var folders = new[] { Paths.InHome(".local", "bin"), Paths.InHome(".grok", "bin"), Paths.InHome(".amp", "bin"), Paths.InHome(".opencode", "bin"),
                              Path.Combine(Paths.Local, "cursor-agent"), Path.Combine(Paths.Local, "agy", "bin"), Path.Combine(Paths.Local, "Programs", "OpenAI", "Codex", "bin"), Path.Combine(Paths.Roaming, "npm") }
            .Concat((Environment.GetEnvironmentVariable("PATH") ?? "").Split(Path.PathSeparator)).Where(Path.IsPathFullyQualified);
        string[] endings = OperatingSystem.IsWindows() ? [".exe", ".cmd"] : [""];
        return folders.SelectMany(folder => endings.Select(ending => Path.Combine(folder, name + ending))).FirstOrDefault(File.Exists);
    }

    // 子进程只拿到必需的环境变量，避免带入启动者的配置
    private static readonly string[] Inherited =
    [
        "SystemRoot", "SystemDrive", "windir", "ComSpec", "PATHEXT", "TEMP", "TMP", "TMPDIR", "USERPROFILE", "HOMEDRIVE", "HOMEPATH", "HOME", "USERNAME", "USERDOMAIN", "USER", "APPDATA", "LOCALAPPDATA",
        "ProgramData", "ProgramFiles", "ProgramFiles(x86)", "ProgramW6432", "CommonProgramFiles", "PROCESSOR_ARCHITECTURE", "NUMBER_OF_PROCESSORS", "OS", "PATH",
    ];

    public static ProcessStartInfo StartInfo(string executable, Dictionary<string, string>? extra = null)
    {
        var info = new ProcessStartInfo(executable) { UseShellExecute = false, WorkingDirectory = Path.GetTempPath() };
        var own = Inherited.Select(name => (name, value: Environment.GetEnvironmentVariable(name))).Where(x => x.value != null).ToList();
        info.Environment.Clear();
        foreach (var (name, value) in own) info.Environment[name] = value;
        foreach (var (name, value) in extra ?? []) info.Environment[name] = value;
        return info;
    }

    /// 运行并返回标准输出；null 表示没能启动。
    /// input 不为空时写入标准输入；until 返回 true 时提前结束。
    public static Result? Run(string executable, string[] arguments, TimeSpan timeout, Dictionary<string, string>? env = null, string? input = null, Func<byte[], bool>? until = null)
    {
        // .cmd 由 cmd.exe 解释，参数里的这些字符会被当成命令
        if (executable.EndsWith(".cmd", StringComparison.OrdinalIgnoreCase) && arguments.Any(argument => argument.IndexOfAny(['"', '&', '|', '<', '>', '^', '%', '!', '\r', '\n']) >= 0)) return null;
        var info = StartInfo(executable, env);
        info.CreateNoWindow = true;
        info.RedirectStandardInput = info.RedirectStandardOutput = info.RedirectStandardError = true;
        foreach (var argument in arguments) info.ArgumentList.Add(argument);

        using var process = new Process { StartInfo = info };
        try { if (!process.Start()) return null; }
        catch (Exception e) when (e is Win32Exception or InvalidOperationException) { return null; }
        void Kill()
        {
            try { process.Kill(entireProcessTree: true); }
            catch (Exception e) when (e is InvalidOperationException or Win32Exception or NotSupportedException or AggregateException) { }
        }

        using var timer = new Timer(_ => Kill(), null, timeout, Timeout.InfiniteTimeSpan);
        process.ErrorDataReceived += (_, _) => { };
        process.BeginErrorReadLine();
        using var output = new MemoryStream();
        try
        {
            if (input != null)
            {
                process.StandardInput.BaseStream.Write(Encoding.UTF8.GetBytes(input));
                process.StandardInput.BaseStream.Flush();
            }
            if (until == null) process.StandardInput.Close();
        }
        catch (IOException) { }   // 对方已经退出
        try
        {
            var buffer = new byte[8192];
            for (int count; (count = process.StandardOutput.BaseStream.Read(buffer)) > 0;)
            {
                output.Write(buffer, 0, count);
                if (until?.Invoke(output.ToArray()) == true) { Kill(); break; }
            }
        }
        catch (IOException) { }
        if (!process.WaitForExit(TimeSpan.FromSeconds(5))) { Kill(); return new(-1, output.ToArray()); }
        return new(process.ExitCode, output.ToArray());
    }
}
