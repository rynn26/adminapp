using Microsoft.AspNetCore.Mvc;
using Dms.Api.DTOs;
using Dms.Api.Services;

namespace Dms.Api.Controllers;

public class AuthController : BaseController
{
    public AuthController(ISupabaseService supabaseService) : base(supabaseService) { }

    [HttpPost("login")]
    public async Task<IActionResult> Login([FromBody] LoginRequest request)
    {
        try
        {
            var session = await Supabase.Auth.SignIn(request.Email, request.Password);
            if (session == null || session.AccessToken == null)
                return Unauthorized("Invalid credentials");

            return Ok(new AuthResponseDto
            {
                AccessToken = session.AccessToken,
                RefreshToken = session.RefreshToken ?? "",
                UserId = session.User?.Id ?? "",
                Email = session.User?.Email ?? ""
            });
        }
        catch (Exception ex)
        {
            return Unauthorized(ex.Message);
        }
    }
}
