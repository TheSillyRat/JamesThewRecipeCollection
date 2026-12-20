using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class AnnouncementTranslation : BaseEntity
{
    public int AnnouncementId { get; set; }
    public string LangCode { get; set; } = "en";
    public string Headline { get; set; } = string.Empty;
    public string ChefNotes { get; set; } = string.Empty;

    public Announcement Announcement { get; set; } = null!;
}
