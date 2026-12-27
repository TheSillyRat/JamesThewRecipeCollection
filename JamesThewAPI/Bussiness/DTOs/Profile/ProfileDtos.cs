using System.ComponentModel.DataAnnotations;

namespace JamesThewAPI.Bussiness.DTOs.Profile;

public class UserProfileDto
{
    public int Id { get; set; }
    public string FullName { get; set; } = "";
    public string Email { get; set; } = "";
    public string? Phone { get; set; }
    public string? City { get; set; }
    public string? Bio { get; set; }
    public string? AvatarUrl { get; set; }
    public string PreferredLang { get; set; } = "en";
    public string Role { get; set; } = "Member";
    public bool IsActive { get; set; }
    public bool IsActiveMember { get; set; }
    public DateTime CreatedAt { get; set; }
    public int MyTipsCount { get; set; }
    public int MyRecipesCount { get; set; }
    public SubscriptionSummaryDto? CurrentSubscription { get; set; }
    public List<PaymentHistoryItemDto> PaymentHistory { get; set; } = [];
}

public class SubscriptionSummaryDto
{
    public int Id { get; set; }
    public string PlanCode { get; set; } = "";
    public string PlanName { get; set; } = "";
    public decimal PriceUsd { get; set; }
    public string Status { get; set; } = "";
    public DateTime StartDate { get; set; }
    public DateTime EndDate { get; set; }
    public bool IsExpired { get; set; }
}

public class PaymentHistoryItemDto
{
    public int Id { get; set; }
    public string ReceiptCode { get; set; } = "";
    public string Method { get; set; } = "";
    public decimal AmountUsd { get; set; }
    public decimal? AmountVnd { get; set; }
    public string? CardBrand { get; set; }
    public string? CardLast4 { get; set; }
    public string Status { get; set; } = "";
    public DateTime CreatedAt { get; set; }
}

public class UpdateProfileRequestDto
{
    [Required(ErrorMessage = "Full name is required.")]
    [StringLength(150, MinimumLength = 2, ErrorMessage = "Full name must be between 2 and 150 characters.")]
    public string FullName { get; set; } = "";

    [MaxLength(30)]
    [RegularExpression(@"^$|^[0-9+\-\s()]{7,20}$", ErrorMessage = "Phone number format is invalid.")]
    public string? Phone { get; set; }

    [MaxLength(100)] public string? City { get; set; }
    [MaxLength(500)] public string? Bio { get; set; }
    [MaxLength(500)] public string? AvatarUrl { get; set; }

    [Required]
    [RegularExpression("^(en|vi)$", ErrorMessage = "Preferred language must be 'en' or 'vi'.")]
    public string PreferredLang { get; set; } = "en";
}
