using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class ContestEntry : BaseEntity
{
    public int ContestId { get; set; }
    public int? UserId { get; set; } 
    public string? GuestName { get; set; }
    public string? GuestEmail { get; set; }
    public string? GuestPhone { get; set; }
    public string Title { get; set; } = string.Empty;
    public string? IngredientsJson { get; set; }
    public string? StepsJson { get; set; }
    public string? TipContent { get; set; }
    public string? ImageUrl { get; set; }
    public int? TasteScore { get; set; }
    public int? CreativityScore { get; set; }
    public int? PresentationScore { get; set; }
    public string? ChefJudgeNotes { get; set; }
    public bool IsWinner { get; set; } = false;
    public DateTime SubmittedAt { get; set; } = DateTime.UtcNow;

    public Contest Contest { get; set; } = null!;
    public User? User { get; set; }
}
