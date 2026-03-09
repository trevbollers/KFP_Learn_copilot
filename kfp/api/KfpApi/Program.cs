using System.Text;
using KfpApi.DTOs;
using KfpApi.Mongo;
using KfpApi.Services;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;

var builder = WebApplication.CreateBuilder(args);

//
// ------------------------------------------------------------------------
//  CORS (REQUIRED for Swagger UI calls to succeed in Docker)
// ------------------------------------------------------------------------
builder.Services.AddCors(options =>
{
    options.AddPolicy("default", policy =>
    {
        policy.AllowAnyOrigin()
              .AllowAnyHeader()
              .AllowAnyMethod();
    });
});

//
// ------------------------------------------------------------------------
//  Mongo & Services
// ------------------------------------------------------------------------
builder.Services.AddSingleton<MongoContext>();
builder.Services.AddSingleton<JwtService>();
builder.Services.AddScoped<PlanService>();
builder.Services.AddScoped<AuthService>();
builder.Services.AddScoped<TenantService>();

//
// ------------------------------------------------------------------------
//  JWT Authentication
// ------------------------------------------------------------------------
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

//
// ------------------------------------------------------------------------
//  Swagger / OpenAPI (NO version conflicts)
// ------------------------------------------------------------------------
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
        Description = "Input your JWT token: Bearer {token}"
    };

    options.AddSecurityDefinition("Bearer", securityScheme);

    options.AddSecurityRequirement(new OpenApiSecurityRequirement
    {
        { securityScheme, Array.Empty<string>() }
    });
});

//
// ------------------------------------------------------------------------
//  Build
// ------------------------------------------------------------------------
var app = builder.Build();

//
// ------------------------------------------------------------------------
//  Middleware
// ------------------------------------------------------------------------
if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI(c =>
    {
        c.SwaggerEndpoint("/swagger/v1/swagger.json", "KFP SaaS API v1");
        c.RoutePrefix = "swagger";
    });
}

app.UseCors("default");        // <-- REQUIRED FOR SWAGGER CALLS
app.UseAuthentication();
app.UseAuthorization();

//
// ------------------------------------------------------------------------
//  Routes
// ------------------------------------------------------------------------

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

// GET /tenants/{slug}/dashboard
app.MapGet("/tenants/{slug}/dashboard",
    async (string slug, HttpContext http, TenantService tenantService) =>
{
    var userId = http.User.FindFirst("sub")?.Value;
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