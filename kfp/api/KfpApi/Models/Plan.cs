

using MongoDB.Bson;
using MongoDB.Bson.Serialization.Attributes;

namespace KfpApi.Models;

public class Plan
{
    [BsonId]
    [BsonRepresentation(BsonType.String)]
    public string Id { get; set; } = default!;

    [BsonElement("name")]
    public string Name { get; set; } = default!;

    [BsonElement("priceMonthly")]
    public decimal PriceMonthly { get; set; }

    [BsonElement("features")]
    public string[] Features { get; set; } = Array.Empty<string>();
}