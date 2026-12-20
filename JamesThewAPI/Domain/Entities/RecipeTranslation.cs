using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class RecipeTranslation : BaseEntity
{
    public int RecipeId { get; set; }
    public string LangCode { get; set; } = "en";
    public string Title { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;

    public Recipe Recipe { get; set; } = null!;
}
