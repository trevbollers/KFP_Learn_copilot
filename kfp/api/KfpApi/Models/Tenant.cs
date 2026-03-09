using MongoDB.Bson;
using MongoDB.Bson.Serialization.Attributes;

namespace KfpApi.Models;

public class Tenant
{
    [BsonId]
    [BsonRepresentation(BsonType.String)]
    public string Id { get; set; } = default!;

    [BsonElement("name")]
    public string Name { get; set; } = default!;

    [BsonElement("slug")]
    public string Slug { get; set; } = default!;

    [BsonElement("planId")]
    public string PlanId { get; set; } = default!;
}