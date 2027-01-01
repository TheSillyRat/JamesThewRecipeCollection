using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class PaymentTransaction : BaseEntity
{
    public int UserId { get; set; }
    public int SubscriptionId { get; set; }
    public string Method { get; set; } = string.Empty; // Card | VietQR
    public decimal AmountUsd { get; set; }
    public decimal? AmountVnd { get; set; }
    public string? CardBrand { get; set; }
    public string? CardLast4 { get; set; }
    public string ReceiptCode { get; set; } = string.Empty; // JT-REC-... hoặc JT-QR-...
    public string Status { get; set; } = "Pending";         // Pending | Paid | Failed
    public DateTime? QrExpiresAt { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public string? PayPalOrderId { get; set; }
    public string? PayPalCaptureId { get; set; }
    public DateTime? PaidAt { get; set; }

    public User User { get; set; } = null!;
    public Subscription Subscription { get; set; } = null!;
}
