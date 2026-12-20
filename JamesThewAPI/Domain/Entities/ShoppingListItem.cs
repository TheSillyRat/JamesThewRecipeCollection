using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class ShoppingListItem : BaseEntity
{
    public int UserId { get; set; }
    public int? RecipeId { get; set; }
    public string ItemName { get; set; } = string.Empty;
    public string? QuantityText { get; set; }
    public bool IsChecked { get; set; } = false;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public User User { get; set; } = null!;
    public Recipe? Recipe { get; set; }
}
