namespace JamesThewAPI.Bussiness.DTOs.Payments;

public class SubscriptionPlanDto
{
    public int Id { get; set; }
    public string Code { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public decimal PriceUsd { get; set; }
    public int DurationDays { get; set; }
}

public class CreateOrderRequestDto
{
    public string PlanCode { get; set; } = string.Empty;
}

public class CreateOrderResponseDto
{
    public string OrderId { get; set; } = string.Empty;
    public string ApprovalUrl { get; set; } = string.Empty;
    public decimal AmountUsd { get; set; }
    public string PlanCode { get; set; } = string.Empty;
}

public class CaptureOrderRequestDto
{
    public string OrderId { get; set; } = string.Empty;
}

public class PaymentReceiptDto
{
    public string ReceiptCode { get; set; } = string.Empty;
    public string PlanCode { get; set; } = string.Empty;
    public decimal AmountUsd { get; set; }
    public string Method { get; set; } = string.Empty;
    public string? PayPalCaptureId { get; set; }
    public DateTime? PaidAt { get; set; }
    public DateTime ValidUntil { get; set; }
    public string Status { get; set; } = string.Empty;
}
