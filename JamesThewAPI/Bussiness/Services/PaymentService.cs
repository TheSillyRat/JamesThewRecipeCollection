using JamesThew.Infrastructure.Persistence;
using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.DTOs.Payments;
using JamesThewAPI.Bussiness.Interfaces;
using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace JamesThewAPI.Bussiness.Services;

public class PaymentService(
    ApplicationDbContext db,
    ICurrentUserService currentUserService,
    IPayPalClient payPalClient) : IPaymentService
{
    public async Task<List<SubscriptionPlanDto>> GetActivePlansAsync(string lang, CancellationToken ct = default)
    {
        var plans = await db.SubscriptionPlans
            .AsNoTracking()
            .Where(p => p.IsActive)
            .ToListAsync(ct);

        var normalizedLang = LanguageHelper.Normalize(lang);
        var isVi = normalizedLang == "vi";
        return plans.Select(p => new SubscriptionPlanDto
        {
            Id = p.Id,
            Code = p.Code,
            Name = isVi ? p.NameVi : p.NameEn,
            PriceUsd = p.PriceUsd,
            DurationDays = p.DurationDays
        }).ToList();
    }

    public async Task<CreateOrderResponseDto> CreatePayPalOrderAsync(string planCode, CancellationToken ct = default)
    {
        var userId = currentUserService.UserId;
        if (!userId.HasValue)
        {
            throw new UnauthorizedAccessDomainException("Sign in to create a payment order.");
        }

        var plan = await db.SubscriptionPlans
            .AsNoTracking()
            .FirstOrDefaultAsync(p => p.Code.ToLower() == planCode.ToLower() && p.IsActive, ct);

        if (plan == null)
        {
            throw new DomainException("Subscription plan not found or inactive.", 404);
        }

        var (orderId, approvalUrl) = await payPalClient.CreateOrderAsync(plan.PriceUsd, plan.NameEn, plan.Code, ct);

        var tx = new PaymentTransaction
        {
            UserId = userId.Value,
            Method = "PayPal",
            AmountUsd = plan.PriceUsd,
            PayPalOrderId = orderId,
            Status = "Pending",
            CreatedAt = DateTime.UtcNow,
            // Since SubscriptionId is non-nullable, we create a pending Subscription placeholder
            Subscription = new Subscription
            {
                UserId = userId.Value,
                PlanId = plan.Id,
                Status = "Pending",
                StartDate = DateTime.UtcNow,
                EndDate = DateTime.UtcNow
            }
        };

        db.PaymentTransactions.Add(tx);
        await db.SaveChangesAsync(ct);

        return new CreateOrderResponseDto
        {
            OrderId = orderId,
            ApprovalUrl = approvalUrl,
            AmountUsd = plan.PriceUsd,
            PlanCode = plan.Code
        };
    }

    public async Task<PaymentReceiptDto> CapturePayPalOrderAsync(string orderId, CancellationToken ct = default)
    {
        var userId = currentUserService.UserId;
        if (!userId.HasValue)
        {
            throw new UnauthorizedAccessDomainException("Sign in to capture a payment order.");
        }

        var tx = await db.PaymentTransactions
            .Include(t => t.Subscription)
            .ThenInclude(s => s.Plan)
            .FirstOrDefaultAsync(t => t.PayPalOrderId == orderId, ct);

        if (tx == null)
        {
            throw new DomainException("Payment transaction not found.", 404);
        }

        if (tx.UserId != userId.Value)
        {
            throw new ForbiddenAccessException("You do not own this transaction.");
        }

        // Idempotency
        if (tx.Status == "Paid")
        {
            return new PaymentReceiptDto
            {
                ReceiptCode = tx.ReceiptCode,
                PlanCode = tx.Subscription.Plan.Code,
                AmountUsd = tx.AmountUsd,
                Method = tx.Method,
                PayPalCaptureId = tx.PayPalCaptureId,
                PaidAt = tx.PaidAt,
                ValidUntil = tx.Subscription.EndDate,
                Status = tx.Status
            };
        }

        var (isCompleted, captureId, payerEmail) = await payPalClient.CaptureOrderAsync(orderId, ct);

        if (!isCompleted)
        {
            tx.Status = "Failed";
            await db.SaveChangesAsync(ct);
            throw new DomainException("PayPal payment was not completed.", 400);
        }

        await using var transaction = await db.Database.BeginTransactionAsync(ct);
        try
        {
            var user = await db.Users.FirstOrDefaultAsync(u => u.Id == userId.Value, ct);
            if (user == null) throw new DomainException("User not found.", 404);

            var now = DateTime.UtcNow;

            // Find max end date of existing active subscriptions
            var existingActiveEnd = await db.Subscriptions
                .Where(s => s.UserId == userId.Value && s.Status == "Active" && s.EndDate > now)
                .Select(s => s.EndDate)
                .OrderByDescending(e => e)
                .FirstOrDefaultAsync(ct);

            var baseDate = existingActiveEnd != default ? existingActiveEnd : now;
            var endDate = baseDate.AddDays(tx.Subscription.Plan.DurationDays);

            // Update pending Subscription
            tx.Subscription.Status = "Active";
            tx.Subscription.StartDate = baseDate;
            tx.Subscription.EndDate = endDate;

            if (user.Role == "Guest")
            {
                user.Role = "Member";
            }

            tx.Status = "Paid";
            tx.PayPalCaptureId = captureId;
            tx.PaidAt = now;
            tx.ReceiptCode = $"JT-REC-{now:yyyyMMdd}-{Random.Shared.Next(1000, 10000)}";

            await db.SaveChangesAsync(ct);
            await transaction.CommitAsync(ct);

            return new PaymentReceiptDto
            {
                ReceiptCode = tx.ReceiptCode,
                PlanCode = tx.Subscription.Plan.Code,
                AmountUsd = tx.AmountUsd,
                Method = tx.Method,
                PayPalCaptureId = tx.PayPalCaptureId,
                PaidAt = tx.PaidAt,
                ValidUntil = tx.Subscription.EndDate,
                Status = tx.Status
            };
        }
        catch
        {
            await transaction.RollbackAsync(ct);
            throw;
        }
    }

    public async Task CancelPayPalOrderAsync(string orderId, CancellationToken ct = default)
    {
        var userId = currentUserService.UserId;
        if (!userId.HasValue)
        {
            throw new UnauthorizedAccessDomainException("Sign in to cancel a payment order.");
        }

        var tx = await db.PaymentTransactions
            .FirstOrDefaultAsync(t => t.PayPalOrderId == orderId, ct);

        if (tx == null) return;

        if (tx.UserId != userId.Value)
        {
            throw new ForbiddenAccessException("You do not own this transaction.");
        }

        if (tx.Status == "Pending")
        {
            tx.Status = "Cancelled";
            await db.SaveChangesAsync(ct);
        }
    }

    public async Task<List<PaymentReceiptDto>> GetPaymentHistoryAsync(CancellationToken ct = default)
    {
        var userId = currentUserService.UserId;
        if (!userId.HasValue)
        {
            throw new UnauthorizedAccessDomainException("Sign in to view payment history.");
        }

        var transactions = await db.PaymentTransactions
            .AsNoTracking()
            .Include(t => t.Subscription)
            .ThenInclude(s => s.Plan)
            .Where(t => t.UserId == userId.Value && t.Status == "Paid")
            .OrderByDescending(t => t.PaidAt ?? t.CreatedAt)
            .ToListAsync(ct);

        return transactions.Select(tx => new PaymentReceiptDto
        {
            ReceiptCode = tx.ReceiptCode,
            PlanCode = tx.Subscription.Plan.Code,
            AmountUsd = tx.AmountUsd,
            Method = tx.Method,
            PayPalCaptureId = tx.PayPalCaptureId,
            PaidAt = tx.PaidAt,
            ValidUntil = tx.Subscription.EndDate,
            Status = tx.Status
        }).ToList();
    }
}
