using Microsoft.AspNetCore.Mvc;
using Dms.Api.Services;
using Supabase;

namespace Dms.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public abstract class BaseController : ControllerBase
{
    protected readonly Client Supabase;

    protected BaseController(ISupabaseService supabaseService)
    {
        Supabase = supabaseService.Client;
    }

    protected string? CurrentUserId => User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
}
