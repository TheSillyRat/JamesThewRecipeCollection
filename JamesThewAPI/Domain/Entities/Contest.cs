using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class Contest : BaseEntity
{
    public string EntryType { get; set; } = "Recipe"; // Recipe | Tip
    public string Status { get; set; } = "Upcoming";  // Upcoming | Open | Reviewing | Announced
    public DateTime SubmissionStartAt { get; set; }
    public DateTime SubmissionEndAt { get; set; }
    public int CreatedBy { get; set; }
    public User Creator { get; set; } = null!;
    public ICollection<ContestTranslation> Translations { get; set; } = new List<ContestTranslation>();
    public ICollection<ContestEntry> Entries { get; set; } = new List<ContestEntry>();
}
