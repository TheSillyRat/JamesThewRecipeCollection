using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class FaqTranslation : BaseEntity
{
    public int FaqId { get; set; }
    public string LangCode { get; set; } = "en";
    public string Question { get; set; } = string.Empty;
    public string Answer { get; set; } = string.Empty;

    public Faq Faq { get; set; } = null!;
}
