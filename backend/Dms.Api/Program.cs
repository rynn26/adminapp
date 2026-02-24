using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.IdentityModel.Tokens;
using System.Text;
using Dms.Api.Services;

var builder = WebApplication.CreateBuilder(args);

// Add services to the container.
builder.Services.AddControllers();

// Supabase Service Injection
builder.Services.AddSingleton<ISupabaseService, SupabaseService>();
builder.Services.AddScoped<IAuditService, AuditService>();

// Configure Authentication (Supabase uses JWT)
var supabaseSettings = builder.Configuration.GetSection("Supabase");
var jwtSecret = supabaseSettings["AnonKey"]; 

builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.Authority = supabaseSettings["Url"] + "/auth/v1";
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuerSigningKey = true,
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtSecret!)),
            ValidateIssuer = false, // Supabase issuer varies per project host
            ValidateAudience = true,
            ValidAudience = "authenticated"
        };
    });

var app = builder.Build();

app.UseHttpsRedirection();

app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();

app.Run();
