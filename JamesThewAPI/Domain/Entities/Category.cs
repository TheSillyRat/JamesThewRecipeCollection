using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class Category : BaseEntity
{
    public string Slug { get; set; } = string.Empty; // juices, non-vegetarian, vegetarian, italian
    public int DisplayOrder { get; set; }

    public ICollection<CategoryTranslation> Translations { get; set; } = new List<CategoryTranslation>();
    public ICollection<Recipe> Recipes { get; set; } = new List<Recipe>();
}
