using System.ComponentModel.DataAnnotations;
using JamesThewAPI.Bussiness.Common;

namespace JamesThewAPI.Bussiness.DTOs.Feedback;

public class CreateFeedbackRequestDto
{
    [Required] public string TargetType { get; set; } = "Recipe"; // Recipe | Site
    public int? RecipeId { get; set; }
    [Range(1, 5)] public int Rating { get; set; }
    [Required, MaxLength(1000)] public string Comment { get; set; } = string.Empty;
    [MaxLength(500)] public string? ImageUrl { get; set; }
    [MaxLength(120)] public string? GuestName { get; set; }
    [MaxLength(255)] public string? GuestEmail { get; set; }
}

public class ReplyFeedbackRequestDto
{
    [Required, MaxLength(1000)] public string ChefReply { get; set; } = string.Empty;
}

public class FeedbackItemDto
{
    public int Id { get; set; }
    public string TargetType { get; set; } = "Recipe";
    public int? RecipeId { get; set; }
    public string? RecipeSlug { get; set; }
    public string? RecipeTitle { get; set; }
    public int? UserId { get; set; }
    public string AuthorName { get; set; } = string.Empty;
    public string? AuthorEmail { get; set; }
    public bool IsGuest { get; set; }
    public int Rating { get; set; }
    public string Comment { get; set; } = string.Empty;
    public string? ImageUrl { get; set; }
    public string? ChefReply { get; set; }
    public DateTime? RepliedAt { get; set; }
    public DateTime CreatedAt { get; set; }
}

public class FeedbackSummaryDto
{
    public int TotalCount { get; set; }
    public int RecipeFeedbackCount { get; set; }
    public int SiteFeedbackCount { get; set; }
    public int UnrepliedCount { get; set; }
    public double AverageRating { get; set; }
    public Dictionary<int, int> RatingBreakdown { get; set; } = new()
    {
        [5] = 0,
        [4] = 0,
        [3] = 0,
        [2] = 0,
        [1] = 0
    };
}

public class RecipeFeedbackPageDto
{
    public FeedbackSummaryDto Summary { get; set; } = new();
    public PagedResultDto<FeedbackItemDto> Page { get; set; } = new();
}
