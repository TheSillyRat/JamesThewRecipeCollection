namespace JamesThewAPI.Infrastructure.JWT;

public class JwtOptions
{
    public const string SectionName = "Jwt";

    public string Issuer { get; set; } = "JamesThewAPI";
    public string Audience { get; set; } = "JamesThewClients";
    public string SecretKey { get; set; } = string.Empty;
    public int AccessTokenMinutes { get; set; } = 60;
    public int RefreshTokenDays { get; set; } = 14;
}
