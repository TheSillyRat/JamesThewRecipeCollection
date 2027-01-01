using System.ComponentModel.DataAnnotations;

namespace JamesThewAPI.Bussiness.DTOs.Tips;

public class TipDto
{
    public int Id { get; set; }
    public string Slug { get; set; } = "";
    public int AuthorId { get; set; }
    public string AuthorName { get; set; } = "";
    public string AuthorRole { get; set; } = "";
    public string? ImageUrl { get; set; }
    public bool IsFree { get; set; }
    public bool IsLocked { get; set; }
    public string Status { get; set; } = "Published";
    public string Title { get; set; } = "";
    public string Summary { get; set; } = "";
    public string? Content { get; set; }
    public int ReadTimeMinutes { get; set; }
    public string ResolvedLanguage { get; set; } = "en";
    public bool IsFallback { get; set; }
    public bool CanEdit { get; set; }
    public bool CanDelete { get; set; }
    public DateTime CreatedAt { get; set; }
    public List<TipTranslationDto> Translations { get; set; } = [];
}

public class TipTranslationDto
{
    public string LangCode { get; set; } = "en";
    public string Title { get; set; } = "";
    public string Content { get; set; } = "";
}

public class UpsertTipRequestDto
{
    [MaxLength(250)] public string? TitleEn { get; set; }
    public string? ContentEn { get; set; }
    [MaxLength(250)] public string? TitleVi { get; set; }
    public string? ContentVi { get; set; }
    [MaxLength(500)] public string? ImageUrl { get; set; }
    public bool IsFree { get; set; } = true;
    public string Status { get; set; } = "Published";
}
