using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class Recipe : BaseEntity
{
    public string Slug { get; set; } = string.Empty;
    public int CategoryId { get; set; }
    public int AuthorId { get; set; }
    public string? ImageUrl { get; set; }
    public int BaseServings { get; set; } = 2;
    public bool IsFree { get; set; } = false;
    public string Status { get; set; } = "Published"; // Published | Hidden
    public int ViewCount { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;

    public Category Category { get; set; } = null!;
    public User Author { get; set; } = null!;
    public ICollection<RecipeTranslation> Translations { get; set; } = new List<RecipeTranslation>();
    public ICollection<RecipeIngredient> Ingredients { get; set; } = new List<RecipeIngredient>();
    public ICollection<RecipeStep> Steps { get; set; } = new List<RecipeStep>();
    public ICollection<Feedback> Feedbacks { get; set; } = new List<Feedback>();
}
