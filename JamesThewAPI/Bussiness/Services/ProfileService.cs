using JamesThew.Infrastructure.Persistence;
using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.DTOs.Profile;
using JamesThewAPI.Bussiness.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace JamesThewAPI.Bussiness.Services;

public class ProfileService(ApplicationDbContext db, ICurrentUserService currentUser) : IProfileService
{
    public async Task<UserProfileDto> GetMyProfileAsync(string lang, CancellationToken ct = default)
    {
        var userId = currentUser.UserId
            ?? throw new UnauthorizedAccessDomainException("Sign in to view your profile.");

        return await BuildProfileDtoAsync(userId, lang, ct);
    }

    public async Task<UserProfileDto> UpdateMyProfileAsync(UpdateProfileRequestDto request, string lang, CancellationToken ct = default)
    {
        var userId = currentUser.UserId
            ?? throw new UnauthorizedAccessDomainException("Sign in to update your profile.");

        var user = await db.Users.FirstOrDefaultAsync(u => u.Id == userId && u.IsActive, ct)
            ?? throw new NotFoundException("User account was not found.");

        user.FullName = request.FullName.Trim();
        user.Phone = NullIfBlank(request.Phone);
        user.City = NullIfBlank(request.City);
        user.Bio = NullIfBlank(request.Bio);
        if (request.AvatarUrl != null) user.AvatarUrl = NullIfBlank(request.AvatarUrl);
        user.PreferredLang = LanguageHelper.Normalize(request.PreferredLang);

        await db.SaveChangesAsync(ct);
        return await BuildProfileDtoAsync(userId, user.PreferredLang, ct);
    }

    private async Task<UserProfileDto> BuildProfileDtoAsync(int userId, string lang, CancellationToken ct)
    {
        var user = await db.Users
            .AsNoTracking()
            .Include(u => u.Subscriptions).ThenInclude(s => s.Plan)
            .Include(u => u.Subscriptions).ThenInclude(s => s.Transactions)
            .FirstOrDefaultAsync(u => u.Id == userId, ct)
            ?? throw new NotFoundException("User account was not found.");

        var now = DateTime.UtcNow;
        var normLang = LanguageHelper.Normalize(lang);

        var latestSub = user.Subscriptions
            .OrderByDescending(s => s.Status == "Active" && s.EndDate > now)
            .ThenByDescending(s => s.EndDate)
            .FirstOrDefault();

        var isActiveSub = latestSub != null && latestSub.Status == "Active" && latestSub.EndDate > now;
        var isAdmin = user.Role.Equals("Admin", StringComparison.OrdinalIgnoreCase);

        var myTipsCount = await db.Tips.CountAsync(t => t.AuthorId == userId, ct);
        var myRecipesCount = await db.Recipes.CountAsync(r => r.AuthorId == userId, ct);

        var transactions = user.Subscriptions
            .SelectMany(s => s.Transactions)
            .OrderByDescending(t => t.CreatedAt)
            .Take(10)
            .Select(t => new PaymentHistoryItemDto
            {
                Id = t.Id,
                ReceiptCode = t.ReceiptCode,
                Method = t.Method,
                AmountUsd = t.AmountUsd,
                AmountVnd = t.AmountVnd,
                CardBrand = t.CardBrand,
                CardLast4 = t.CardLast4,
                Status = t.Status,
                CreatedAt = t.CreatedAt
            })
            .ToList();

        return new UserProfileDto
        {
            Id = user.Id,
            FullName = user.FullName,
            Email = user.Email,
            Phone = user.Phone,
            City = user.City,
            Bio = user.Bio,
            AvatarUrl = user.AvatarUrl,
            PreferredLang = user.PreferredLang,
            Role = user.Role,
            IsActive = user.IsActive,
            IsActiveMember = isAdmin || isActiveSub,
            CreatedAt = user.CreatedAt,
            MyTipsCount = myTipsCount,
            MyRecipesCount = myRecipesCount,
            CurrentSubscription = latestSub == null ? null : new SubscriptionSummaryDto
            {
                Id = latestSub.Id,
                PlanCode = latestSub.Plan.Code,
                PlanName = normLang == "vi" ? latestSub.Plan.NameVi : latestSub.Plan.NameEn,
                PriceUsd = latestSub.Plan.PriceUsd,
                Status = isActiveSub ? "Active" : "Expired",
                StartDate = latestSub.StartDate,
                EndDate = latestSub.EndDate,
                IsExpired = !isActiveSub
            },
            PaymentHistory = transactions
        };
    }

    private static string? NullIfBlank(string? value)
        => string.IsNullOrWhiteSpace(value) ? null : value.Trim();
}
