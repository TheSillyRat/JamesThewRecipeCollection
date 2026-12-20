using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class CategoryTranslation : BaseEntity
{
    public int CategoryId { get; set; }
    public string LangCode { get; set; } = "en"; // en | vi
    public string Name { get; set; } = string.Empty;

    public Category Category { get; set; } = null!;
}
