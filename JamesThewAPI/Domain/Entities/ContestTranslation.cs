using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class ContestTranslation : BaseEntity
{
    public int ContestId { get; set; }
    public string LangCode { get; set; } = "en";
    public string Title { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public string? PrizeInfo { get; set; }

    public Contest Contest { get; set; } = null!;
}
