using JamesThewAPI.Bussiness.DTOs.Payments;
using JamesThewAPI.Bussiness.Interfaces;
using Microsoft.AspNetCore.Mvc;

namespace JamesThewAPI.API.Controllers;

[ApiController]
[Route("api/v1/payments")]
public class PaymentsController(
    IPaymentService paymentService,
    ICurrentUserService currentUserService) : ControllerBase
{
    [HttpGet("plans")]
    public async Task<ActionResult<List<SubscriptionPlanDto>>> GetPlans(CancellationToken ct)
    {
        var lang = currentUserService.Language;
        var plans = await paymentService.GetActivePlansAsync(lang, ct);
        return Ok(plans);
    }

    [HttpPost("create-order")]
    public async Task<ActionResult<CreateOrderResponseDto>> CreateOrder([FromBody] CreateOrderRequestDto request, CancellationToken ct)
    {
        var result = await paymentService.CreatePayPalOrderAsync(request.PlanCode, ct);
        return Ok(result);
    }

    [HttpPost("capture-order")]
    public async Task<ActionResult<PaymentReceiptDto>> CaptureOrder([FromBody] CaptureOrderRequestDto request, CancellationToken ct)
    {
        var result = await paymentService.CapturePayPalOrderAsync(request.OrderId, ct);
        return Ok(result);
    }

    [HttpPost("cancel-order")]
    public async Task<IActionResult> CancelOrder([FromBody] CaptureOrderRequestDto request, CancellationToken ct)
    {
        await paymentService.CancelPayPalOrderAsync(request.OrderId, ct);
        return NoContent();
    }

    [HttpGet("history")]
    public async Task<ActionResult<List<PaymentReceiptDto>>> GetHistory(CancellationToken ct)
    {
        var history = await paymentService.GetPaymentHistoryAsync(ct);
        return Ok(history);
    }
}
