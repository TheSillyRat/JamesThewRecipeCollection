using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class ClassRegistration : BaseEntity
{
    public int ClassId { get; set; }
    public int? UserId { get; set; } 
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string Phone { get; set; } = string.Empty;
    public string Status { get; set; } = "Confirmed"; // Confirmed | Cancelled
    public DateTime RegisteredAt { get; set; } = DateTime.UtcNow;

    public WeekendClass WeekendClass { get; set; } = null!;
    public User? User { get; set; }
}
