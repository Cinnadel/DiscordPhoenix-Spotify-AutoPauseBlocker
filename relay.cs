// Sits between Discord and Spotify's Web API and drops only the "pause" command.
// Everything else goes to https://api.spotify.com unchanged.
// Reachable from this PC only. Never logs headers, tokens, or query strings.
using System;
using System.IO;
using System.Net;
using System.Net.Http;
using System.Threading;
using System.Threading.Tasks;

static class Relay
{
    const string Upstream = "https://api.spotify.com";
    static readonly string LogPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "blocked.log");
    static readonly object LogLock = new object();
    static HttpClient client;

    static void Log(string msg)
    {
        try
        {
            lock (LogLock)
            {
                var f = new FileInfo(LogPath);
                if (f.Exists && f.Length > 200000) f.Delete();
                File.AppendAllText(LogPath, DateTime.Now + "  " + msg + Environment.NewLine);
            }
        }
        catch { }
    }

    static int Main(string[] args)
    {
        string port = args.Length > 0 ? args[0] : "47653";
        ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;
        ServicePointManager.DefaultConnectionLimit = 20;
        ServicePointManager.Expect100Continue = false;
        client = new HttpClient(new HttpClientHandler { AllowAutoRedirect = false, UseCookies = false });
        client.Timeout = TimeSpan.FromSeconds(30);

        var listener = new HttpListener();
        listener.Prefixes.Add("http://127.0.0.1:" + port + "/");
        try { listener.Start(); }
        catch (Exception e) { Log("Relay failed to start: " + e.Message); return 1; }

        while (true)
        {
            HttpListenerContext ctx;
            try { ctx = listener.GetContext(); }
            catch (HttpListenerException) { Thread.Sleep(100); continue; }
            Task.Run(() => Handle(ctx));
        }
    }

    static async Task Handle(HttpListenerContext ctx)
    {
        var req = ctx.Request;
        var res = ctx.Response;
        try
        {
            string path = req.RawUrl.Split('?')[0].TrimEnd('/');
            if (path == "/nopause-check") { res.StatusCode = 204; res.Close(); return; }
            if (req.HttpMethod == "PUT" && path == "/v1/me/player/pause")
            {
                Log("Blocked a Discord auto-pause");
                res.StatusCode = 204; // same answer Spotify gives on success
                res.Close();
                return;
            }

            var msg = new HttpRequestMessage(new HttpMethod(req.HttpMethod), Upstream + req.RawUrl);
            if (req.HttpMethod != "GET" && req.HttpMethod != "HEAD")
            {
                var body = new MemoryStream();
                await req.InputStream.CopyToAsync(body);
                msg.Content = new ByteArrayContent(body.ToArray());
            }
            foreach (string name in req.Headers.AllKeys)
            {
                string n = name.ToLowerInvariant();
                if (n == "host" || n == "connection" || n == "content-length" || n == "transfer-encoding" || n == "expect") continue;
                if (!msg.Headers.TryAddWithoutValidation(name, req.Headers[name]) && msg.Content != null)
                    msg.Content.Headers.TryAddWithoutValidation(name, req.Headers[name]);
            }

            using (var up = await client.SendAsync(msg))
            {
                byte[] data = await up.Content.ReadAsByteArrayAsync();
                res.StatusCode = (int)up.StatusCode;
                foreach (var h in up.Headers) CopyHeader(res, h.Key, string.Join(", ", h.Value));
                foreach (var h in up.Content.Headers) CopyHeader(res, h.Key, string.Join(", ", h.Value));
                if (res.StatusCode != 204 && res.StatusCode != 304 && req.HttpMethod != "HEAD")
                {
                    res.ContentLength64 = data.Length;
                    await res.OutputStream.WriteAsync(data, 0, data.Length);
                }
                res.Close();
            }
        }
        catch (Exception e)
        {
            Log("Could not relay a request: " + e.GetBaseException().GetType().Name);
            try { res.StatusCode = 502; res.Close(); } catch { try { res.Abort(); } catch { } }
        }
    }

    static void CopyHeader(HttpListenerResponse res, string name, string value)
    {
        string n = name.ToLowerInvariant();
        if (n == "content-length" || n == "transfer-encoding" || n == "connection" || n == "keep-alive") return;
        try { res.Headers[name] = value; } catch { }
    }
}
