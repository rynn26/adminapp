using Supabase;

namespace Dms.Api.Services;

public interface ISupabaseService
{
    Client Client { get; }
}

public class SupabaseService : ISupabaseService
{
    private readonly Client _client;

    public SupabaseService(IConfiguration configuration)
    {
        var url = configuration["Supabase:Url"];
        var key = configuration["Supabase:AnonKey"];
        
        var options = new SupabaseOptions
        {
            AutoRefreshToken = true,
            AutoConnectRealtime = true
        };

        _client = new Client(url, key, options);
    }

    public Client Client => _client;
}
