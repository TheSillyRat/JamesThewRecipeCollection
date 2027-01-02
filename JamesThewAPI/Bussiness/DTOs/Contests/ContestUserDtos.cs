using System.ComponentModel.DataAnnotations;

namespace JamesThewAPI.Bussiness.DTOs.Contests;

public class ContestWinnerSummaryDto
{
    public int WinnerEntryId { get; set; }
    public string WinnerDisplayName { get; set; } = string.Empty;
    public bool IsGuestWinner { get; set; }
    public string WinningDishTitle { get; set; } = string.Empty;
    public string Headline { get; set; } = string.Empty;
    public string ChefNotes { get; set; } = string.Empty;
    public int? TotalScore { get; set; }
    public DateTime PublishedAt { get; set; }
}

public class PublicContestDto
{
    public int Id { get; set; }
    public string EntryType { get; set; } = "Recipe";
    public string Status { get; set; } = "Upcoming";
    public DateTime SubmissionStartAt { get; set; }
    public DateTime SubmissionEndAt { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public string? PrizeInfo { get; set; }
    public int EntryCount { get; set; }
    public bool CanSubmit { get; set; }
    public bool HasUserSubmitted { get; set; }
    public string ResolvedLanguage { get; set; } = "en";
    public bool IsFallback { get; set; }
    public ContestWinnerSummaryDto? WinnerAnnouncement { get; set; }
}

public class SubmitContestEntryRequestDto
{
    [Required, MaxLength(200)] public string Title { get; set; } = string.Empty;
    public List<string>? Ingredients { get; set; }
    public List<string>? Steps { get; set; }
    public string? TipContent { get; set; }
    [MaxLength(500)] public string? ImageUrl { get; set; }
    [MaxLength(120)] public string? GuestName { get; set; }
    [MaxLength(255)] public string? GuestEmail { get; set; }
    [MaxLength(30)] public string? GuestPhone { get; set; }
}

public class ContestEntryPublicDto
{
    public int Id { get; set; }
    public int ContestId { get; set; }
    public string ContestTitle { get; set; } = string.Empty;
    public string EntryType { get; set; } = "Recipe";
    public string Title { get; set; } = string.Empty;
    public string ParticipantName { get; set; } = string.Empty;
    public bool IsGuest { get; set; }
    public List<string> Ingredients { get; set; } = [];
    public List<string> Steps { get; set; } = [];
    public string? TipContent { get; set; }
    public string? ImageUrl { get; set; }
    public int? TasteScore { get; set; }
    public int? CreativityScore { get; set; }
    public int? PresentationScore { get; set; }
    public int? TotalScore => TasteScore.HasValue && CreativityScore.HasValue && PresentationScore.HasValue
        ? TasteScore.Value + CreativityScore.Value + PresentationScore.Value
        : null;
    public string? ChefJudgeNotes { get; set; }
    public bool IsWinner { get; set; }
    public DateTime SubmittedAt { get; set; }
}
