using KfpApi.Models;
using KfpApi.Mongo;
using MongoDB.Driver;

namespace KfpApi.Services;

public record TenantDashboardResult(bool Found, bool Authorized, string? TenantName, string? PlanId, string? Role);

public class TenantService
{
    private readonly IMongoCollection<Tenant> _tenants;
    private readonly IMongoCollection<Membership> _memberships;

    public TenantService(MongoContext ctx)
    {
        _tenants = ctx.Collection<Tenant>("tenants");
        _memberships = ctx.Collection<Membership>("memberships");
    }

    public async Task<TenantDashboardResult> GetDashboardAsync(string slug, string userId)
    {
        var tenant = await _tenants.Find(t => t.Slug == slug)
                                   .FirstOrDefaultAsync();

        if (tenant is null)
            return new TenantDashboardResult(false, false, null, null, null);

        var membership = await _memberships
            .Find(m => m.UserId == userId && m.TenantId == tenant.Id)
            .FirstOrDefaultAsync();

        if (membership is null)
            return new TenantDashboardResult(true, false, null, null, null);

        return new TenantDashboardResult(
            Found: true,
            Authorized: true,
            TenantName: tenant.Name,
            PlanId: tenant.PlanId,
            Role: membership.Role
        );
    }
}
