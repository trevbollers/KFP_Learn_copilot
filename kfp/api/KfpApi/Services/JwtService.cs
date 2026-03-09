using System.IdentityModel.Tokens.Jwt;
using System.Text;
using Microsoft.IdentityModel.Tokens;

namespace KfpApi.Services;

public class JwtService
{
    private readonly SymmetricSecurityKey _key;

    public JwtService(IConfiguration config)
    {
        var secret = config["JWT_SECRET"];
        if (string.IsNullOrWhiteSpace(secret))
            throw new Exception("JWT_SECRET is missing.");
        _key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(secret));
    }

    public SymmetricSecurityKey GetKey() => _key;

    public string CreateToken(string userId)
    {
        var handler = new JwtSecurityTokenHandler();
        var creds = new SigningCredentials(_key, SecurityAlgorithms.HmacSha256);

        var token = handler.CreateJwtSecurityToken(
            issuer: null,
            audience: null,
            subject: new System.Security.Claims.ClaimsIdentity(new[]
            {
                new System.Security.Claims.Claim("sub", userId)
            }),
            expires: DateTime.UtcNow.AddDays(1),
            signingCredentials: creds
        );

        return handler.WriteToken(token);
    }
}
