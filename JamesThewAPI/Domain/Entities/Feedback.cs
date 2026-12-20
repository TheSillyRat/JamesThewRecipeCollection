using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class Feedback : BaseEntity
{
    public string TargetType { get; set; } = "Recipe"; 
    public int? RecipeId { get; set; }             
    public int? UserId { get; set; }                  
    public string? GuestName { get; set; }
    public string? GuestEmail { get; set; }
    public int Rating { get; set; }                    
    public string Comment { get; set; } = string.Empty;
    public string? ImageUrl { get; set; }
    public string? ChefReply { get; set; }
    public DateTime? RepliedAt { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public Recipe? Recipe { get; set; }
    public User? User { get; set; }
}
