using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class TipTranslation : BaseEntity
{
    public int TipId { get; set; }
    public string LangCode { get; set; } = "en";
    public string Title { get; set; } = string.Empty;
    public string Content { get; set; } = string.Empty;

    public Tip Tip { get; set; } = null!;
}
