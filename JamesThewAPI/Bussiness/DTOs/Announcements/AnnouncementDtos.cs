namespace JamesThewAPI.Bussiness.DTOs.Announcements;

public class AnnouncementDto
{
    public int Id { get; set; }
    public int ContestId { get; set; }
    public string ContestTitle { get; set; } = "";
    public string? ContestPrize { get; set; }
    public string EntryType { get; set; } = "Recipe";
    public int WinnerEntryId { get; set; }
    public string WinnerDisplayName { get; set; } = "";
    public bool IsGuestWinner { get; set; }
    public string WinnerRoleLabel { get; set; } = "";
    public string WinningDishTitle { get; set; } = "";
    public string? WinningDishImageUrl { get; set; }
    public int? TotalScore { get; set; }
    public string Headline { get; set; } = "";
    public string ChefNotes { get; set; } = "";
    public string ResolvedLanguage { get; set; } = "en";
    public bool IsFallback { get; set; }
    public DateTime PublishedAt { get; set; }
}
