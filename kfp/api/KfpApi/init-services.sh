###############################################################################
# 1. Models (Mongo-safe, BSON annotated)
###############################################################################
mkdir -p Models

# User
cat << 'EOF' > Models/User.cs
using MongoDB.Bson;
using MongoDB.Bson.Serialization.Attributes;

namespace KfpApi.Models;

public class User
{
    [BsonId]
    [BsonRepresentation(BsonType.String)]
    public string Id { get; set; } = default!;

    [BsonElement("email")]
    public string Email { get; set; } = default!;

    [BsonElement("passwordHash")]
    public string PasswordHash { get; set; } = default!;
}
EOF

# Tenant
cat << 'EOF' > Models/Tenant.cs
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
EOF

# Membership
cat << 'EOF' > Models/Membership.cs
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
EOF

# Plan
cat << 'EOF' > Models/Plan.cs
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
EOF