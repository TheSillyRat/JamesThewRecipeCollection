namespace JamesThewAPI.Bussiness.DTOs.DevAuth;

public class DevPersonaDto
{
    public int Id { get; set; }
    public string FullName { get; set; } = "";
    public string Email { get; set; } = "";
    public string Role { get; set; } = "";
    public string? AvatarUrl { get; set; }
    public string PreferredLang { get; set; } = "en";
    public bool IsActiveMember { get; set; }
    public string Label { get; set; } = "";
}
