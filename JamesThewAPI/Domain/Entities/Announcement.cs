using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class Announcement : BaseEntity
{
    public int ContestId { get; set; }
    public int WinnerEntryId { get; set; }
    public DateTime PublishedAt { get; set; } = DateTime.UtcNow;

    public Contest Contest { get; set; } = null!;
    public ContestEntry WinnerEntry { get; set; } = null!;
    public ICollection<AnnouncementTranslation> Translations { get; set; } = new List<AnnouncementTranslation>();
}
