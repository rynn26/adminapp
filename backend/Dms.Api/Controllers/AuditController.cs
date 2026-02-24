using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Dms.Api.Models;
using Dms.Api.Services;

namespace Dms.Api.Controllers;

[Authorize]
public class AuditController : BaseController
{
    public AuditController(ISupabaseService supabaseService) : base(supabaseService) { }

    [HttpGet]
    public async Task<IActionResult> GetLogs([FromQuery] int limit = 50)
    {
        var response = await Supabase.From<ActivityLog>()
            .Order(x => x.CreatedAt, Postgrest.Constants.Ordering.Descending)
            .Limit(limit)
            .Get();

        return Ok(response.Models);
    }
}
