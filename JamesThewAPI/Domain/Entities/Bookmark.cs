using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class Bookmark : BaseEntity
{
    public int UserId { get; set; }
    public int RecipeId { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public User User { get; set; } = null!;
    public Recipe Recipe { get; set; } = null!;
}
