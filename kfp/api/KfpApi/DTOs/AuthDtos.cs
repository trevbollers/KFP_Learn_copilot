namespace KfpApi.DTOs {
    public record RegisterRequest(string Email, string Password, string TenantName, string TenantSlug, string PlanId);
    public record LoginRequest(string Email, string Password);
}
