#!/usr/bin/env bash
set -euo pipefail

echo "📦 Installing Swagger (Swashbuckle) for .NET 8..."
# Use a known-stable 6.x line that works well with .NET 8
dotnet add package Swashbuckle.AspNetCore --version 6.7.0 > /dev/null

echo "🧾 Rewriting Program.cs with Swagger + JWT + services..."

cat <<'EOF' > Program.cs
using System.Text;
using KfpApi.DTOs;
using KfpApi.Mongo;
using KfpApi.Services;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;

var builder = WebApplication.CreateBuilder(args);

// Mongo & services
builder.Services.AddSingleton<MongoContext>();
builder.Services.AddSingleton<JwtService>();
builder.Services.AddScoped<PlanService>();
builder.Services.AddScoped<AuthService>();
builder.Services.AddScoped<TenantService>();

// JWT auth
var jwtSecret = builder.Configuration["JWT_SECRET"];
if (string.IsNullOrWhiteSpace(jwtSecret))
    throw new Exception("JWT_SECRET is missing.");

var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtSecret));

builder.Services
    .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.TokenValidationParameters = new()
        {
            ValidateIssuer = false,
            ValidateAudience = false,
            IssuerSigningKey = key
        };
    });

builder.Services.AddAuthorization();

// Swagger / OpenAPI
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(options =>
{
    options.SwaggerDoc("v1", new OpenApiInfo
    {
        Title = "KFP SaaS API",
        Version = "v1",
        Description = "Knife Fork Plate multi-tenant SaaS API"
    });

    var securityScheme = new OpenApiSecurityScheme
    {
        Name = "Authorization",
        Type = SecuritySchemeType.Http,
        Scheme = "bearer",
        BearerFormat = "JWT",
        In = ParameterLocation.Header,
        Description = "Input your JWT token as: Bearer {token}"
    };

    options.AddSecurityDefinition("Bearer", securityScheme);

    options.AddSecurityRequirement(new OpenApiSecurityRequirement
    {
        { securityScheme, Array.Empty<string>() }
    });
});

var app = builder.Build();

// Swagger middleware
if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI(c =>
    {
        c.SwaggerEndpoint("/swagger/v1/swagger.json", "KFP SaaS API v1");
        c.RoutePrefix = "swagger";
    });
}

app.UseAuthentication();
app.UseAuthorization();

// GET /plans
app.MapGet("/plans", async (PlanService planService) =>
{
    var plans = await planService.GetPlansAsync();
    return Results.Ok(plans);
});

// POST /auth/register
app.MapPost("/auth/register", async (RegisterRequest req, AuthService authService) =>
{
    var result = await authService.RegisterAsync(req);
    if (!result.Success)
        return Results.BadRequest(new { error = result.Error });

    return Results.Ok(new { token = result.Token, tenantSlug = result.TenantSlug });
});

// POST /auth/login
app.MapPost("/auth/login", async (LoginRequest req, AuthService authService) =>
{
    var result = await authService.LoginAsync(req);
    if (!result.Success)
        return Results.BadRequest(new { error = result.Error });

    return Results.Ok(new { token = result.Token, tenantSlug = result.TenantSlug });
});

// GET /tenants/{slug}/dashboard (protected)
app.MapGet("/tenants/{slug}/dashboard",
    async (string slug, HttpContext httpContext, TenantService tenantService) =>
{
    var userId = httpContext.User.FindFirst("sub")?.Value;
    if (userId is null)
        return Results.Unauthorized();

    var result = await tenantService.GetDashboardAsync(slug, userId);
    if (!result.Found)
        return Results.NotFound();
    if (!result.Authorized)
        return Results.Forbid();

    return Results.Ok(new
    {
        tenantName = result.TenantName,
        plan = result.PlanId,
        role = result.Role
    });
});

app.Run();
EOF

echo "✅ Program.cs updated with Swagger + JWT + services."
echo "➡ Now run: dotnet restore && dotnet build"
echo "➡ Then from /kfp/infra: docker-compose restart api"
echo "➡ Visit: http://localhost:5000/swagger"