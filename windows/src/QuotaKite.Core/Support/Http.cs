using System.Net;
using System.Net.Http.Headers;

namespace QuotaKite;

public static class Http
{
    /// Status 为 -1 表示没有连上
    public sealed record Response(int Status, byte[] Body, TimeSpan? RetryAfter);

    // 不留 cookie，也不跟随重定向，以免把凭证带到别的域名
    private static readonly HttpClient Client = new(new SocketsHttpHandler { AllowAutoRedirect = false, UseCookies = false, AutomaticDecompression = DecompressionMethods.All, PooledConnectionIdleTimeout = TimeSpan.FromSeconds(20) })
    {
        Timeout = TimeSpan.FromSeconds(15), MaxResponseContentBufferSize = 4 << 20,
    };

    /// 同步请求，只能在后台线程调用。body 不为空时用 POST
    public static Response Send(string url, Dictionary<string, string> headers, string? body = null, string contentType = "application/json")
    {
        using var request = new HttpRequestMessage(body == null ? HttpMethod.Get : HttpMethod.Post, url);
        request.Headers.TryAddWithoutValidation("User-Agent", "QuotaKite");
        foreach (var (name, value) in headers) request.Headers.TryAddWithoutValidation(name, value);
        if (body != null)
        {
            request.Content = new StringContent(body);
            request.Content.Headers.ContentType = new MediaTypeHeaderValue(contentType);
        }
        try
        {
            using var response = Client.SendAsync(request).GetAwaiter().GetResult();
            var retry = response.Headers.RetryAfter;
            return new((int)response.StatusCode, response.Content.ReadAsByteArrayAsync().GetAwaiter().GetResult(), retry?.Delta ?? (retry?.Date is { } date ? date - DateTimeOffset.UtcNow : null));
        }
        catch (Exception e) when (e is HttpRequestException or TaskCanceledException or IOException) { return new(-1, [], null); }
    }

    public static Dictionary<string, string> Bearer(string token) => new() { ["Authorization"] = "Bearer " + token, ["Accept"] = "application/json" };

    public static FetchResult Problem(Response response) => response.Status switch
    {
        -1 => Failure.Offline,
        401 or 403 => Failure.SignedOut,
        429 => new FetchResult(null, Failure.TooFrequent, response.RetryAfter > TimeSpan.Zero ? response.RetryAfter : TimeSpan.FromMinutes(15)),
        _ => Failure.Status(response.Status),
    };
}
