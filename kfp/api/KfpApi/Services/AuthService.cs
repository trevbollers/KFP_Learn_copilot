using KfpApi.DTOs;
using KfpApi.Models;
using KfpApi.Mongo;
using MongoDB.Driver;

namespace KfpApi.Services;

public record AuthResult(bool Success, string? Error, string? Token, string? TenantSlug);

public class AuthService
{
    private readonly IMongoCollection<User> _users;
    private readonly IMongoCollection<Tenant> _tenants;
    private readonly IMongoCollection<Membership> _memberships;
    private readonly JwtService _jwt;

    public AuthService(MongoContext ctx, JwtService jwt)
    {
        _users = ctx.Collection<User>("users");
        _tenants = ctx.Collection<Tenant>("tenants");
        _memberships = ctx.Collection<Membership>("memberships");
        _jwt = jwt;
    }

    private string HashPassword(string password)
        => BCrypt.Net.BCrypt.HashPassword(password);

    private bool VerifyPassword(string password, string hash)
        => BCrypt.Net.BCrypt.Verify(password, hash);

    public async Task<AuthResult> RegisterAsync(RegisterRequest req)
    {
        var existing = await _users
            .Find(u => u.Email == req.Email)
            .FirstOrDefaultAsync();

        if (existing is not null)
            return new AuthResult(false, "email_taken", null, null);

        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            Email = req.Email,
            PasswordHash = HashPassword(req.Password)
        };
        await _users.InsertOneAsync(user);

        var tenant = new Tenant
        {
            Id = Guid.NewGuid().ToString(),
            Name = req.TenantName,
            Slug = req.TenantSlug.ToLowerInvariant(),
            PlanId = req.PlanId
        };
        await _tenants.InsertOneAsync(tenant);

        var membership = new Membership
        {
            Id = Guid.NewGuid().ToString(),
            UserId = user.Id,
            TenantId = tenant.Id,
            Role = "owner"
        };
        await _memberships.InsertOneAsync(membership);

        var token = _jwt.CreateToken(user.Id);
        return new AuthResult(true, null, token, tenant.Slug);
    }

    public async Task<AuthResult> LoginAsync(LoginRequest req)
    {
        var user = await _users
            .Find(u => u.Email == req.Email)
            .FirstOrDefaultAsync();

        if (user is null || !VerifyPassword(req.Password, user.PasswordHash))
            return new AuthResult(false, "invalid_credentials", null, null);

        var membership = await _memberships
            .Find(m => m.UserId == user.Id)
            .FirstOrDefaultAsync();

        if (membership is null)
            return new AuthResult(false, "no_membership", null, null);

        var tenant = await _tenants
            .Find(t => t.Id == membership.TenantId)
            .FirstOrDefaultAsync();

        if (tenant is null)
            return new AuthResult(false, "no_tenant", null, null);

        var token = _jwt.CreateToken(user.Id);
        return new AuthResult(true, null, token, tenant.Slug);
    }
}