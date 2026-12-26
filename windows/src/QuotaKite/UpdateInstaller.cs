using System.Diagnostics;

namespace QuotaKite;

internal static class UpdateInstaller
{
    private static readonly string Setup = Path.Combine(Paths.Support, "updates", UpdateChecker.Release.Asset);

    // The installer closes the running app. Clean up the download on the next launch.
    public static void CleanUp()
    {
        try { File.Delete(Setup); }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException) { }
    }

    public static async Task Run(UpdateChecker.Release release)
    {
        if (release.Digest == null || UpdateChecker.Newer(release.Tag, Program.Version) == null) throw new InvalidOperationException();
        var folder = Directory.CreateDirectory(Path.GetDirectoryName(Setup)!);
        CleanUp();
        try
        {
            // Release downloads redirect to GitHub's asset host. Never forward provider credentials.
            using var client = new HttpClient(new HttpClientHandler { UseCookies = false });
            using var timeout = new CancellationTokenSource(TimeSpan.FromMinutes(5));
            using (var response = await client.GetStreamAsync(release.Download, timeout.Token))
            using (var file = new FileStream(Setup, FileMode.CreateNew, FileAccess.Write, FileShare.None, 81920, useAsync: true))
                await response.CopyToAsync(file, timeout.Token);
            // Keep the operating system's checks for downloaded executables.
            File.WriteAllText(Setup + ":Zone.Identifier", $"[ZoneTransfer]\r\nZoneId=3\r\nHostUrl={release.Download}\r\n");
            using var input = File.OpenRead(Setup);
            if (!await Task.Run(() => release.Verifies(input))) throw new InvalidDataException();
            using var setup = Process.Start(new ProcessStartInfo(Setup) { UseShellExecute = true, WorkingDirectory = folder.FullName }) ?? throw new InvalidOperationException();
            await setup.WaitForExitAsync();
        }
        catch (System.ComponentModel.Win32Exception e) when (e.NativeErrorCode == 1223) { }   // User cancelled.
        finally { CleanUp(); }
    }
}
