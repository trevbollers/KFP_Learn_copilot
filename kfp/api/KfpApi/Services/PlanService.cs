using KfpApi.Models;
using KfpApi.Mongo;
using MongoDB.Driver;

namespace KfpApi.Services;

public class PlanService
{
    private readonly IMongoCollection<Plan> _plans;

    public PlanService(MongoContext ctx)
    {
        _plans = ctx.Collection<Plan>("plans");
    }

    public async Task<List<Plan>> GetPlansAsync()
        => await _plans.Find(_ => true).ToListAsync();
}
