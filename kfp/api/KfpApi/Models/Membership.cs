using MongoDB.Bson;
using MongoDB.Bson.Serialization.Attributes;

namespace KfpApi.Models;

public class Membership
{
    [BsonId]
    [BsonRepresentation(BsonType.String)]
    public string Id { get; set; } = default!;

    [BsonElement("userId")]
    public string UserId { get; set; } = default!;

    [BsonElement("tenantId")]
    public string TenantId { get; set; } = default!;

    [BsonElement("role")]
    public string Role { get; set; } = default!;
}