using JamesThewAPI.Bussiness.DTOs.Payments;

namespace JamesThewAPI.Bussiness.Interfaces;

public interface IPaymentService
{
    Task<List<SubscriptionPlanDto>> GetActivePlansAsync(string lang, CancellationToken ct = default);
    Task<CreateOrderResponseDto> CreatePayPalOrderAsync(string planCode, CancellationToken ct = default);
    Task<PaymentReceiptDto> CapturePayPalOrderAsync(string orderId, CancellationToken ct = default);
    Task CancelPayPalOrderAsync(string orderId, CancellationToken ct = default);
    Task<List<PaymentReceiptDto>> GetPaymentHistoryAsync(CancellationToken ct = default);
}
