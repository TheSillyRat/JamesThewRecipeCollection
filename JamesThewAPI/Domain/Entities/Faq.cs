using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class Faq : BaseEntity
{
    public int DisplayOrder { get; set; }
    public string? QuickLinkUrl { get; set; }
    public bool IsActive { get; set; } = true;

    public ICollection<FaqTranslation> Translations { get; set; } = new List<FaqTranslation>();
}
