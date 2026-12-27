using System.ComponentModel.DataAnnotations;

namespace JamesThewAPI.Bussiness.DTOs.Contests;

public class ContestAdminDto
{
    public int Id { get; set; }
    public string EntryType { get; set; } = "Recipe";
    public string Status { get; set; } = "Upcoming";
    public DateTime SubmissionStartAt { get; set; }
    public DateTime SubmissionEndAt { get; set; }
    public bool IsDeadlinePassed { get; set; }
    public int CreatedBy { get; set; }
    public string CreatorName { get; set; } = "";
    public string Title { get; set; } = "";
    public string Description { get; set; } = "";
    public string? PrizeInfo { get; set; }
    public string ResolvedLanguage { get; set; } = "en";
    public bool IsFallback { get; set; }
    public int TotalEntries { get; set; }
    public int ScoredEntries { get; set; }
    public int? WinnerEntryId { get; set; }
    public string? WinnerName { get; set; }
    public string? WinnerDishTitle { get; set; }
    public List<string> AllowedNextStatuses { get; set; } = [];
    public List<ContestTranslationDto> Translations { get; set; } = [];
}

public class ContestTranslationDto
{
    public string LangCode { get; set; } = "en";
    public string Title { get; set; } = "";
    public string Description { get; set; } = "";
    public string? PrizeInfo { get; set; }
}

public class UpsertContestRequestDto
{
    [Required] public string EntryType { get; set; } = "Recipe";
    public string Status { get; set; } = "Upcoming";
    [Required] public DateTime SubmissionStartAt { get; set; }
    [Required] public DateTime SubmissionEndAt { get; set; }
    [Required, MaxLength(250)] public string TitleEn { get; set; } = "";
    [Required] public string DescriptionEn { get; set; } = "";
    [MaxLength(500)] public string? PrizeInfoEn { get; set; }
    [MaxLength(250)] public string? TitleVi { get; set; }
    public string? DescriptionVi { get; set; }
    [MaxLength(500)] public string? PrizeInfoVi { get; set; }
}

public class UpdateContestStatusRequestDto
{
    [Required] public string Status { get; set; } = "";
}

public class ContestEntryReviewDto
{
    public int Id { get; set; }
    public int ContestId { get; set; }
    public int? UserId { get; set; }
    public bool IsGuest => UserId == null;
    public string ParticipantName { get; set; } = "";
    public string? ParticipantEmail { get; set; }
    public string? ParticipantPhone { get; set; }
    public string ParticipantRoleLabel { get; set; } = "";
    public string Title { get; set; } = "";
    public string? IngredientsJson { get; set; }
    public string? StepsJson { get; set; }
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

public class JudgeContestEntryRequestDto
{
    [Range(1, 10)] public int TasteScore { get; set; }
    [Range(1, 10)] public int CreativityScore { get; set; }
    [Range(1, 10)] public int PresentationScore { get; set; }
    [MaxLength(1500)] public string? ChefJudgeNotes { get; set; }
}

public class AnnounceWinnerRequestDto
{
    [Required] public int WinnerEntryId { get; set; }
    [Required, MaxLength(250)] public string HeadlineEn { get; set; } = "";
    [Required] public string ChefNotesEn { get; set; } = "";
    [MaxLength(250)] public string? HeadlineVi { get; set; }
    public string? ChefNotesVi { get; set; }
}
