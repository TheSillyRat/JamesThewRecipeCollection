using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class SubscriptionPlan : BaseEntity
{
    public string Code { get; set; } = string.Empty; // monthly | yearly
    public string NameEn { get; set; } = string.Empty;
    public string NameVi { get; set; } = string.Empty;
    public decimal PriceUsd { get; set; }            // 10.00 | 100.00
    public int DurationDays { get; set; }            // 30 | 365
    public bool IsActive { get; set; } = true;
}
