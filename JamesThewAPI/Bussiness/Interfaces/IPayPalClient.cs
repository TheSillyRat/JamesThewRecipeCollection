namespace JamesThewAPI.Bussiness.Interfaces;

public interface IPayPalClient
{
    Task<string> GetAccessTokenAsync(CancellationToken ct = default);
    Task<(string OrderId, string ApprovalUrl)> CreateOrderAsync(decimal amountUsd, string planName, string planCode, CancellationToken ct = default);
    Task<(bool IsCompleted, string? CaptureId, string? PayerEmail)> CaptureOrderAsync(string orderId, CancellationToken ct = default);
}
