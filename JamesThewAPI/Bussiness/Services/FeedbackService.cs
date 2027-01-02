using JamesThew.Infrastructure.Persistence;
using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.DTOs.Feedback;
using JamesThewAPI.Bussiness.Interfaces;
using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace JamesThewAPI.Bussiness.Services;

public class FeedbackService(ApplicationDbContext db, ICurrentUserService currentUser) : IFeedbackService
{
    private void EnsureAdmin()
    {
        if (!currentUser.UserId.HasValue)
            throw new UnauthorizedAccessDomainException("Admin authentication is required.");
        if (!currentUser.IsAdmin)
            throw new ForbiddenAccessException("Admin privileges are required to manage feedback.");
    }

    public async Task<RecipeFeedbackPageDto> GetRecipeFeedbackAsync(
        int recipeId, int page, int pageSize, string lang, CancellationToken ct = default)
    {
        page = Math.Max(1, page);
        pageSize = Math.Clamp(pageSize, 1, 50);

        var recipeExists = await db.Recipes
            .AsNoTracking()
            .AnyAsync(r => r.Id == recipeId && r.Status == "Published", ct);
        if (!recipeExists)
            throw new NotFoundException($"Recipe #{recipeId} was not found.");

        var baseQuery = db.Feedbacks
            .AsNoTracking()
            .Where(f => f.TargetType == "Recipe" && f.RecipeId == recipeId);

        var allStatsRows = await baseQuery
            .Select(f => new { f.TargetType, f.Rating, f.ChefReply })
            .ToListAsync(ct);

        var totalCount = allStatsRows.Count;
        var items = await baseQuery
            .OrderByDescending(f => f.CreatedAt)
            .ThenByDescending(f => f.Id)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Include(f => f.User)
            .Include(f => f.Recipe!).ThenInclude(r => r.Translations)
            .ToListAsync(ct);

        return new RecipeFeedbackPageDto
        {
            Summary = BuildSummary(allStatsRows.Select(x => (x.TargetType, x.Rating, x.ChefReply))),
            Page = new PagedResultDto<FeedbackItemDto>
            {
                Items = items.Select(f => MapDto(f, lang, includeEmail: false)).ToList(),
                Page = page,
                PageSize = pageSize,
                TotalCount = totalCount
            }
        };
    }

    public async Task<FeedbackItemDto> CreateFeedbackAsync(
        CreateFeedbackRequestDto request, string lang, CancellationToken ct = default)
    {
        var targetType = NormalizeTargetType(request.TargetType);

        if (request.Rating is < 1 or > 5)
            throw new DomainException("Rating must be between 1 and 5.");

        var comment = (request.Comment ?? string.Empty).Trim();
        if (comment.Length < 5 || comment.Length > 1000)
            throw new DomainException("Feedback comment must be between 5 and 1000 characters.");

        int? recipeId = null;
        if (targetType == "Recipe")
        {
            if (!request.RecipeId.HasValue || request.RecipeId.Value <= 0)
                throw new DomainException("RecipeId is required for recipe feedback.");

            var recipeExists = await db.Recipes
                .AsNoTracking()
                .AnyAsync(r => r.Id == request.RecipeId.Value && r.Status == "Published", ct);
            if (!recipeExists)
                throw new NotFoundException($"Recipe #{request.RecipeId.Value} was not found.");

            recipeId = request.RecipeId.Value;
        }

        int? userId = currentUser.UserId;
        string? guestName = null;
        string? guestEmail = null;

        if (!userId.HasValue)
        {
            guestName = (request.GuestName ?? string.Empty).Trim();
            if (guestName.Length < 2 || guestName.Length > 120)
                throw new DomainException("Guest name must be between 2 and 120 characters.");

            guestEmail = AuthService.NormalizeAndValidateEmail(request.GuestEmail);
        }

        var feedback = new Feedback
        {
            TargetType = targetType,
            RecipeId = recipeId,
            UserId = userId,
            GuestName = guestName,
            GuestEmail = guestEmail,
            Rating = request.Rating,
            Comment = comment,
            ImageUrl = string.IsNullOrWhiteSpace(request.ImageUrl) ? null : request.ImageUrl.Trim(),
            CreatedAt = DateTime.UtcNow
        };

        db.Feedbacks.Add(feedback);
        await db.SaveChangesAsync(ct);

        var loaded = await db.Feedbacks
            .AsNoTracking()
            .Include(f => f.User)
            .Include(f => f.Recipe!).ThenInclude(r => r.Translations)
            .FirstAsync(f => f.Id == feedback.Id, ct);

        return MapDto(loaded, lang, includeEmail: false);
    }

    public async Task<PagedResultDto<FeedbackItemDto>> GetAdminFeedbackAsync(
        string? targetType,
        int? recipeId,
        int? rating,
        string? replyStatus,
        string? searchQuery,
        int page,
        int pageSize,
        string lang,
        CancellationToken ct = default)
    {
        EnsureAdmin();
        page = Math.Max(1, page);
        pageSize = Math.Clamp(pageSize, 1, 50);

        var query = db.Feedbacks
            .AsNoTracking()
            .AsQueryable();

        var targetNorm = (targetType ?? "all").Trim().ToLowerInvariant();
        if (targetNorm == "recipe")
            query = query.Where(f => f.TargetType == "Recipe");
        else if (targetNorm == "site")
            query = query.Where(f => f.TargetType == "Site");

        if (recipeId.HasValue && recipeId.Value > 0)
            query = query.Where(f => f.RecipeId == recipeId.Value);

        if (rating.HasValue && rating.Value is >= 1 and <= 5)
            query = query.Where(f => f.Rating == rating.Value);

        var replyNorm = (replyStatus ?? "all").Trim().ToLowerInvariant();
        if (replyNorm == "replied")
            query = query.Where(f => f.ChefReply != null && f.ChefReply != "");
        else if (replyNorm == "unreplied")
            query = query.Where(f => f.ChefReply == null || f.ChefReply == "");

        if (!string.IsNullOrWhiteSpace(searchQuery))
        {
            var q = searchQuery.Trim().ToLowerInvariant();
            query = query.Where(f =>
                f.Comment.ToLower().Contains(q) ||
                (f.GuestName != null && f.GuestName.ToLower().Contains(q)) ||
                (f.GuestEmail != null && f.GuestEmail.ToLower().Contains(q)) ||
                (f.ChefReply != null && f.ChefReply.ToLower().Contains(q)) ||
                (f.User != null && f.User.FullName.ToLower().Contains(q)) ||
                (f.Recipe != null && f.Recipe.Translations.Any(t => t.Title.ToLower().Contains(q))));
        }

        var totalCount = await query.CountAsync(ct);
        var items = await query
            .OrderByDescending(f => f.CreatedAt)
            .ThenByDescending(f => f.Id)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Include(f => f.User)
            .Include(f => f.Recipe!).ThenInclude(r => r.Translations)
            .ToListAsync(ct);

        return new PagedResultDto<FeedbackItemDto>
        {
            Items = items.Select(f => MapDto(f, lang, includeEmail: true)).ToList(),
            Page = page,
            PageSize = pageSize,
            TotalCount = totalCount
        };
    }

    public async Task<FeedbackSummaryDto> GetAdminFeedbackSummaryAsync(
        string? targetType, int? recipeId, CancellationToken ct = default)
    {
        EnsureAdmin();

        var query = db.Feedbacks.AsNoTracking().AsQueryable();

        var targetNorm = (targetType ?? "all").Trim().ToLowerInvariant();
        if (targetNorm == "recipe")
            query = query.Where(f => f.TargetType == "Recipe");
        else if (targetNorm == "site")
            query = query.Where(f => f.TargetType == "Site");

        if (recipeId.HasValue && recipeId.Value > 0)
            query = query.Where(f => f.RecipeId == recipeId.Value);

        var rows = await query
            .Select(f => new { f.TargetType, f.Rating, f.ChefReply })
            .ToListAsync(ct);

        return BuildSummary(rows.Select(x => (x.TargetType, x.Rating, x.ChefReply)));
    }

    public async Task<FeedbackItemDto> ReplyFeedbackAsync(
        int id, ReplyFeedbackRequestDto request, string lang, CancellationToken ct = default)
    {
        EnsureAdmin();

        var reply = (request.ChefReply ?? string.Empty).Trim();
        if (reply.Length < 2 || reply.Length > 1000)
            throw new DomainException("Chef reply must be between 2 and 1000 characters.");

        var feedback = await db.Feedbacks
            .Include(f => f.User)
            .Include(f => f.Recipe!).ThenInclude(r => r.Translations)
            .FirstOrDefaultAsync(f => f.Id == id, ct)
            ?? throw new NotFoundException($"Feedback #{id} was not found.");

        feedback.ChefReply = reply;
        feedback.RepliedAt = DateTime.UtcNow;
        await db.SaveChangesAsync(ct);

        return MapDto(feedback, lang, includeEmail: true);
    }

    public async Task DeleteFeedbackAsync(int id, CancellationToken ct = default)
    {
        EnsureAdmin();

        var feedback = await db.Feedbacks.FirstOrDefaultAsync(f => f.Id == id, ct)
            ?? throw new NotFoundException($"Feedback #{id} was not found.");

        db.Feedbacks.Remove(feedback);
        await db.SaveChangesAsync(ct);
    }

    private static string NormalizeTargetType(string? raw)
    {
        var norm = (raw ?? string.Empty).Trim().ToLowerInvariant();
        return norm switch
        {
            "recipe" => "Recipe",
            "site" or "general" or "website" => "Site",
            _ => throw new DomainException("TargetType must be either 'Recipe' or 'Site'.")
        };
    }

    private static FeedbackSummaryDto BuildSummary(
        IEnumerable<(string TargetType, int Rating, string? ChefReply)> rows)
    {
        var list = rows.ToList();
        var breakdown = new Dictionary<int, int>
        {
            [5] = 0,
            [4] = 0,
            [3] = 0,
            [2] = 0,
            [1] = 0
        };

        foreach (var r in list)
        {
            if (r.Rating is >= 1 and <= 5)
                breakdown[r.Rating]++;
        }

        return new FeedbackSummaryDto
        {
            TotalCount = list.Count,
            RecipeFeedbackCount = list.Count(x => x.TargetType == "Recipe"),
            SiteFeedbackCount = list.Count(x => x.TargetType == "Site"),
            UnrepliedCount = list.Count(x => string.IsNullOrWhiteSpace(x.ChefReply)),
            AverageRating = list.Count == 0 ? 0 : Math.Round(list.Average(x => x.Rating), 2),
            RatingBreakdown = breakdown
        };
    }

    private static FeedbackItemDto MapDto(Feedback feedback, string lang, bool includeEmail)
    {
        string? recipeTitle = null;
        if (feedback.Recipe != null)
        {
            var (tr, _, _) = LanguageHelper.Resolve(feedback.Recipe.Translations, t => t.LangCode, lang);
            recipeTitle = tr?.Title ?? feedback.Recipe.Slug;
        }

        return new FeedbackItemDto
        {
            Id = feedback.Id,
            TargetType = feedback.TargetType,
            RecipeId = feedback.RecipeId,
            RecipeSlug = feedback.Recipe?.Slug,
            RecipeTitle = recipeTitle,
            UserId = feedback.UserId,
            AuthorName = feedback.User != null ? feedback.User.FullName : (feedback.GuestName ?? "Guest Visitor"),
            AuthorEmail = includeEmail ? (feedback.User?.Email ?? feedback.GuestEmail) : null,
            IsGuest = feedback.UserId == null,
            Rating = feedback.Rating,
            Comment = feedback.Comment,
            ImageUrl = feedback.ImageUrl,
            ChefReply = feedback.ChefReply,
            RepliedAt = feedback.RepliedAt,
            CreatedAt = feedback.CreatedAt
        };
    }
}
