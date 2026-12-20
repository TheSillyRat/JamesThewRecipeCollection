using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class Subscription : BaseEntity
{
    public int UserId { get; set; }
    public int PlanId { get; set; }
    public string Status { get; set; } = "Pending";  // Pending | Active | Expired
    public DateTime StartDate { get; set; }
    public DateTime EndDate { get; set; }

    public User User { get; set; } = null!;
    public SubscriptionPlan Plan { get; set; } = null!;
    public ICollection<PaymentTransaction> Transactions { get; set; } = new List<PaymentTransaction>();
}
