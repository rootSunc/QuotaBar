using System.Runtime.InteropServices;
using System.Text;

namespace QuotaKite;

/// QuotaKite entries in Windows Credential Manager.
public static class Credentials
{
    private const int Generic = 1, LocalMachine = 2;

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    private struct Credential
    {
        public int Flags, Type;
        public string TargetName;
        public string? Comment;
        public long LastWritten;
        public int BlobSize;
        public nint Blob;
        public int Persist, AttributeCount;
        public nint Attributes;
        public string? TargetAlias;
        public string? UserName;
    }

    [DllImport("advapi32", CharSet = CharSet.Unicode, SetLastError = true)] private static extern bool CredWriteW(ref Credential credential, int flags);
    [DllImport("advapi32", CharSet = CharSet.Unicode, SetLastError = true)] private static extern bool CredReadW(string target, int type, int flags, out nint credential);
    [DllImport("advapi32", CharSet = CharSet.Unicode, SetLastError = true)] private static extern bool CredDeleteW(string target, int type, int flags);
    [DllImport("advapi32")] private static extern void CredFree(nint credential);

    public static bool Save(string target, string secret)
    {
        if (!OperatingSystem.IsWindows()) return false;
        var data = Encoding.UTF8.GetBytes(secret);
        var blob = Marshal.AllocHGlobal(data.Length);
        try
        {
            Marshal.Copy(data, 0, blob, data.Length);
            var credential = new Credential { Type = Generic, TargetName = target, UserName = "QuotaKite", Blob = blob, BlobSize = data.Length, Persist = LocalMachine };
            return CredWriteW(ref credential, 0);
        }
        finally { Marshal.FreeHGlobal(blob); }
    }

    public static string? Read(string target)
    {
        if (!OperatingSystem.IsWindows() || !CredReadW(target, Generic, 0, out var pointer)) return null;
        try
        {
            var credential = Marshal.PtrToStructure<Credential>(pointer);
            return Marshal.PtrToStringUTF8(credential.Blob, credential.BlobSize);
        }
        finally { CredFree(pointer); }
    }

    public static void Delete(string target) { if (OperatingSystem.IsWindows()) CredDeleteW(target, Generic, 0); }
}
