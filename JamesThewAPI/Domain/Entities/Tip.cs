using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class Tip : BaseEntity
{
    public string Slug { get; set; } = string.Empty;
    public int AuthorId { get; set; }
    public string? ImageUrl { get; set; }
    public bool IsFree { get; set; } = true;
    public string Status { get; set; } = "Published";
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public User Author { get; set; } = null!;
    public ICollection<TipTranslation> Translations { get; set; } = new List<TipTranslation>();
}
