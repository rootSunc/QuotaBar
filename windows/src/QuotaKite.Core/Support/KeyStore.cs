using System.Collections.Concurrent;
using System.Security.Cryptography;
using System.Text;

namespace QuotaKite;

/// Store API keys in Credential Manager. Settings contain only the account IDs.
public static class KeyStore
{
    private static readonly ConcurrentDictionary<string, string> Cache = [];   // In memory only
    private static string Target(Account account) => Paths.StorageName + "/key/" + account.Key;

    /// Include the provider host in the ID only for services with multiple domains.
    public static string Id(string key, string? host = null) => "key-" + Convert.ToHexStringLower(SHA256.HashData(Encoding.UTF8.GetBytes(key)))[..12] + (host == null ? "" : "@" + host);
    public static bool Owns(Account account) => account.Id.StartsWith("key-", StringComparison.Ordinal);
    public static string? Host(Account account) => account.Id.Split('@') is [_, var host] ? host : null;
    /// Credential Manager allows up to 2560 bytes per entry.
    public static bool IsValid(string key) => key.Length is >= 8 and <= 2048 && key.All(c => c is > ' ' and < (char)127 and not '"' and not '\\');

    public static IEnumerable<Account> Accounts(Provider provider, Settings settings) =>
        settings.Keys.Where(key => key.Provider == provider).Select(key => new Account(provider, key.Id, key.Label, null, true));

    public static string? Read(Account account)
    {
        if (Cache.TryGetValue(account.Key, out var key)) return key;
        key = Credentials.Read(Target(account));
        if (key != null) Cache[account.Key] = key;
        return key;
    }
    public static bool Save(string key, Account account)
    {
        Cache.TryRemove(account.Key, out _);
        return IsValid(key) && Credentials.Save(Target(account), key) && Read(account) == key;
    }
    public static void Delete(Account account) { Cache.TryRemove(account.Key, out _); Credentials.Delete(Target(account)); }
}
