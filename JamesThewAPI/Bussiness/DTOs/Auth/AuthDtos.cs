using System.ComponentModel.DataAnnotations;

namespace JamesThewAPI.Bussiness.DTOs.Auth;

public class RegisterRequestDto
{
    [Required, MaxLength(150)] public string FullName { get; set; } = string.Empty;
    [Required, MaxLength(255)] public string Email { get; set; } = string.Empty;
    [Required, MaxLength(200)] public string Password { get; set; } = string.Empty;
    public string? PreferredLang { get; set; }
    [MaxLength(200)] public string? DeviceInfo { get; set; }
}

public class LoginRequestDto
{
    [Required, MaxLength(255)] public string Email { get; set; } = string.Empty;
    [Required, MaxLength(200)] public string Password { get; set; } = string.Empty;
    [MaxLength(200)] public string? DeviceInfo { get; set; }
}

public class RefreshTokenRequestDto
{
    [Required] public string RefreshToken { get; set; } = string.Empty;
    [MaxLength(200)] public string? DeviceInfo { get; set; }
}

public class LogoutRequestDto
{
    public string? RefreshToken { get; set; }
}

public class AuthUserDto
{
    public int Id { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string Role { get; set; } = "Member";
    public string? AvatarUrl { get; set; }
    public string PreferredLang { get; set; } = "en";
    public bool IsActiveMember { get; set; }
    public string Label { get; set; } = string.Empty;
}

public class AuthResponseDto
{
    public string AccessToken { get; set; } = string.Empty;
    public DateTime AccessTokenExpiresAt { get; set; }
    public string RefreshToken { get; set; } = string.Empty;
    public DateTime RefreshTokenExpiresAt { get; set; }
    public AuthUserDto User { get; set; } = new();
}
