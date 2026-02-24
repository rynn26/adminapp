using Dms.Api.Models;

namespace Dms.Api.Services;

public interface IAuditService
{
    Task LogAsync(string action, string details, string? userId = null);
}

public class AuditService : IAuditService
{
    private readonly ISupabaseService _supabase;

    public AuditService(ISupabaseService supabase)
    {
        _supabase = supabase;
    }

    public async Task LogAsync(string action, string details, string? userId = null)
    {
        var log = new ActivityLog
        {
            UserId = userId,
            Action = action,
            Details = details,
            CreatedAt = DateTime.UtcNow
        };

        await _supabase.Client.From<ActivityLog>().Insert(log);
    }
}
