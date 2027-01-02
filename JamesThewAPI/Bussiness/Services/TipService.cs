using JamesThew.Infrastructure.Persistence;
using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.DTOs.Tips;
using JamesThewAPI.Bussiness.Interfaces;
using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace JamesThewAPI.Bussiness.Services;

public class TipService(ApplicationDbContext db, ICurrentUserService currentUser) : ITipService
{
    public async Task<PagedResultDto<TipDto>> GetTipsAsync(
        int page, int pageSize, string? scope, string? searchQuery, string lang, CancellationToken ct = default)
    {
        page = Math.Max(1, page);
        pageSize = Math.Clamp(pageSize, 1, 50);

        var userId = currentUser.UserId;
        var isAdmin = currentUser.IsAdmin;
        var hasPremium = await currentUser.HasActivePremiumAccessAsync(ct);

        var query = db.Tips
            .AsNoTracking()
            .AsQueryable();

        var scopeNorm = (scope ?? "all").Trim().ToLowerInvariant();
        switch (scopeNorm)
        {
            case "mine":
                if (!userId.HasValue)
                    throw new UnauthorizedAccessDomainException("Sign in to manage your cooking tips.");
                query = query.Where(t => t.AuthorId == userId.Value);
                break;
            case "free":
                query = query.Where(t => t.Status == "Published" && t.IsFree);
                break;
            case "premium" or "members-only":
                query = query.Where(t => t.Status == "Published" && !t.IsFree);
                break;
            case "community":
                query = query.Where(t => t.Status == "Published" && t.Author.Role != "Admin");
                break;
            default:
                if (!isAdmin)
                    query = query.Where(t => t.Status == "Published" || (userId.HasValue && t.AuthorId == userId.Value));
                break;
        }

        var normalizedQuery = SearchRelevanceScorer.Normalize(searchQuery);
        int totalCount;
        List<Tip> tips;

        if (string.IsNullOrEmpty(normalizedQuery))
        {
            totalCount = await query.CountAsync(ct);
            tips = await query
                .OrderByDescending(t => t.CreatedAt)
                .ThenByDescending(t => t.Id)
                .Skip((page - 1) * pageSize)
                .Take(pageSize)
                .Include(t => t.Author)
                .Include(t => t.Translations)
                .ToListAsync(ct);
        }
        else
        {
            var candidates = await query
                .Select(t => new
                {
                    t.Id,
                    t.CreatedAt,
                    t.IsFree,
                    t.AuthorId,
                    Translations = t.Translations.Select(tr => new { tr.Title, tr.Content }).ToList()
                })
                .ToListAsync(ct);

            var ranked = candidates
                .Select(c =>
                {
                    var isOwner = userId.HasValue && c.AuthorId == userId.Value;
                    var isLocked = !c.IsFree && !hasPremium && !isOwner;
                    var visibleContents = isLocked
                        ? c.Translations.Select(tr => SearchRelevanceScorer.MakeTipSummaryPreview(tr.Content))
                        : c.Translations.Select(tr => tr.Content);
                    var score = SearchRelevanceScorer.ScoreTip(
                        normalizedQuery,
                        c.Translations.Select(tr => tr.Title),
                        visibleContents);
                    return new { c.Id, c.CreatedAt, Score = score };
                })
                .Where(x => x.Score > 0)
                .OrderByDescending(x => x.Score)
                .ThenByDescending(x => x.CreatedAt)
                .ThenByDescending(x => x.Id)
                .ToList();

            totalCount = ranked.Count;
            var pageIds = ranked
                .Skip((page - 1) * pageSize)
                .Take(pageSize)
                .Select(x => x.Id)
                .ToList();

            if (pageIds.Count == 0)
            {
                return new PagedResultDto<TipDto>
                {
                    Items = [],
                    Page = page,
                    PageSize = pageSize,
                    TotalCount = totalCount
                };
            }

            var loaded = await db.Tips
                .AsNoTracking()
                .Where(t => pageIds.Contains(t.Id))
                .Include(t => t.Author)
                .Include(t => t.Translations)
                .ToListAsync(ct);

            var byId = loaded.ToDictionary(t => t.Id);
            tips = pageIds
                .Where(id => byId.ContainsKey(id))
                .Select(id => byId[id])
                .ToList();
        }

        return new PagedResultDto<TipDto>
        {
            Items = tips.Select(t => MapTipDto(t, lang, userId, isAdmin, hasPremium, includeAllTranslations: scopeNorm == "mine")).ToList(),
            Page = page,
            PageSize = pageSize,
            TotalCount = totalCount
        };
    }

    public async Task<TipDto> GetTipByIdOrSlugAsync(string idOrSlug, string lang, CancellationToken ct = default)
    {
        var query = db.Tips.AsNoTracking().Include(t => t.Author).Include(t => t.Translations);
        var tip = int.TryParse(idOrSlug, out var id)
            ? await query.FirstOrDefaultAsync(t => t.Id == id, ct)
            : await query.FirstOrDefaultAsync(t => t.Slug == idOrSlug, ct);

        if (tip == null)
            throw new NotFoundException($"Cooking tip '{idOrSlug}' was not found.");

        var userId = currentUser.UserId;
        var isAdmin = currentUser.IsAdmin;
        var hasPremium = await currentUser.HasActivePremiumAccessAsync(ct);

        if (tip.Status != "Published" && !isAdmin && tip.AuthorId != userId)
            throw new NotFoundException($"Cooking tip '{idOrSlug}' was not found.");

        var canManage = userId.HasValue && (tip.AuthorId == userId.Value || isAdmin);
        return MapTipDto(tip, lang, userId, isAdmin, hasPremium, includeAllTranslations: canManage);
    }

    public async Task<TipDto> CreateTipAsync(UpsertTipRequestDto request, string lang, CancellationToken ct = default)
    {
        var userId = currentUser.UserId
            ?? throw new UnauthorizedAccessDomainException("You must sign in as a Member or Admin to publish a cooking tip.");

        ValidateUpsertPayload(request);

        var primaryTitle = !string.IsNullOrWhiteSpace(request.TitleEn) ? request.TitleEn.Trim() : request.TitleVi!.Trim();
        var slug = await EnsureUniqueSlugAsync(SlugHelper.Generate(primaryTitle), null, ct);

        var tip = new Tip
        {
            Slug = slug,
            AuthorId = userId,
            ImageUrl = string.IsNullOrWhiteSpace(request.ImageUrl) ? null : request.ImageUrl.Trim(),
            IsFree = currentUser.IsAdmin ? request.IsFree : true,
            Status = NormalizeStatus(request.Status),
            CreatedAt = DateTime.UtcNow
        };

        UpsertTranslation(tip, "en", request.TitleEn, request.ContentEn);
        UpsertTranslation(tip, "vi", request.TitleVi, request.ContentVi);

        db.Tips.Add(tip);
        await db.SaveChangesAsync(ct);

        return await GetTipByIdOrSlugAsync(tip.Id.ToString(), lang, ct);
    }

    public async Task<TipDto> UpdateTipAsync(int id, UpsertTipRequestDto request, string lang, CancellationToken ct = default)
    {
        var userId = currentUser.UserId
            ?? throw new UnauthorizedAccessDomainException("You must sign in to update a cooking tip.");

        ValidateUpsertPayload(request);

        var tip = await db.Tips
            .Include(t => t.Translations)
            .FirstOrDefaultAsync(t => t.Id == id, ct)
            ?? throw new NotFoundException($"Cooking tip #{id} was not found.");

        if (tip.AuthorId != userId && !currentUser.IsAdmin)
            throw new ForbiddenAccessException("Ownership validation failed: you can only edit cooking tips you authored.");

        tip.ImageUrl = string.IsNullOrWhiteSpace(request.ImageUrl) ? null : request.ImageUrl.Trim();
        if (currentUser.IsAdmin)
        {
            tip.IsFree = request.IsFree;
            tip.Status = NormalizeStatus(request.Status);
        }

        UpsertTranslation(tip, "en", request.TitleEn, request.ContentEn);
        UpsertTranslation(tip, "vi", request.TitleVi, request.ContentVi);

        await db.SaveChangesAsync(ct);
        return await GetTipByIdOrSlugAsync(tip.Id.ToString(), lang, ct);
    }

    public async Task DeleteTipAsync(int id, CancellationToken ct = default)
    {
        var userId = currentUser.UserId
            ?? throw new UnauthorizedAccessDomainException("You must sign in to delete a cooking tip.");

        var tip = await db.Tips
            .Include(t => t.Translations)
            .FirstOrDefaultAsync(t => t.Id == id, ct)
            ?? throw new NotFoundException($"Cooking tip #{id} was not found.");

        if (tip.AuthorId != userId && !currentUser.IsAdmin)
            throw new ForbiddenAccessException("Ownership validation failed: you can only delete cooking tips you authored.");

        // Delete child translations first because FK delete behavior is Restrict
        await using var tx = await db.Database.BeginTransactionAsync(ct);
        db.TipTranslations.RemoveRange(tip.Translations);
        db.Tips.Remove(tip);
        await db.SaveChangesAsync(ct);
        await tx.CommitAsync(ct);
    }

    private void UpsertTranslation(Tip tip, string langCode, string? title, string? content)
    {
        var existing = tip.Translations.FirstOrDefault(t => t.LangCode.Equals(langCode, StringComparison.OrdinalIgnoreCase));
        var hasContent = !string.IsNullOrWhiteSpace(title) && !string.IsNullOrWhiteSpace(content);

        if (hasContent)
        {
            if (existing != null)
            {
                existing.Title = title!.Trim();
                existing.Content = content!.Trim();
            }
            else
            {
                tip.Translations.Add(new TipTranslation
                {
                    TipId = tip.Id,
                    LangCode = langCode,
                    Title = title!.Trim(),
                    Content = content!.Trim()
                });
            }
        }
        else if (existing != null && tip.Translations.Count > 1)
        {
            db.TipTranslations.Remove(existing);
        }
    }

    private static void ValidateUpsertPayload(UpsertTipRequestDto req)
    {
        var hasTitleEn = !string.IsNullOrWhiteSpace(req.TitleEn);
        var hasContentEn = !string.IsNullOrWhiteSpace(req.ContentEn);
        var hasTitleVi = !string.IsNullOrWhiteSpace(req.TitleVi);
        var hasContentVi = !string.IsNullOrWhiteSpace(req.ContentVi);

        if (!(hasTitleEn && hasContentEn) && !(hasTitleVi && hasContentVi))
            throw new DomainException("Please provide both Title and Content in at least one language (English or Vietnamese).");

        if (hasTitleEn != hasContentEn)
            throw new DomainException("English tip translation requires both Title and Content.");

        if (hasTitleVi != hasContentVi)
            throw new DomainException("Vietnamese tip translation requires both Title and Content.");
    }

    private static string NormalizeStatus(string? status)
        => string.Equals(status?.Trim(), "Hidden", StringComparison.OrdinalIgnoreCase) ? "Hidden" : "Published";

    private async Task<string> EnsureUniqueSlugAsync(string baseSlug, int? excludeId, CancellationToken ct)
    {
        var candidate = baseSlug;
        var suffix = 2;
        while (await db.Tips.AnyAsync(t => t.Slug == candidate && (!excludeId.HasValue || t.Id != excludeId.Value), ct))
            candidate = $"{baseSlug}-{suffix++}";

        return candidate;
    }

    private static TipDto MapTipDto(
        Tip tip, string lang, int? userId, bool isAdmin, bool hasPremium, bool includeAllTranslations)
    {
        var (tr, resolvedLang, isFallback) = LanguageHelper.Resolve(tip.Translations, t => t.LangCode, lang);
        var isOwner = userId.HasValue && tip.AuthorId == userId.Value;
        var isLocked = !tip.IsFree && !hasPremium && !isOwner;

        var fullContent = tr?.Content ?? "";
        var summary = SearchRelevanceScorer.MakeTipSummaryPreview(fullContent);
        var words = fullContent.Split(' ', StringSplitOptions.RemoveEmptyEntries).Length;

        return new TipDto
        {
            Id = tip.Id,
            Slug = tip.Slug,
            AuthorId = tip.AuthorId,
            AuthorName = tip.Author.FullName,
            AuthorRole = tip.Author.Role,
            ImageUrl = tip.ImageUrl,
            IsFree = tip.IsFree,
            IsLocked = isLocked,
            Status = tip.Status,
            Title = tr?.Title ?? tip.Slug,
            Summary = summary,
            Content = isLocked ? null : fullContent,
            ReadTimeMinutes = Math.Max(1, (int)Math.Ceiling(words / 180.0)),
            ResolvedLanguage = resolvedLang,
            IsFallback = isFallback,
            CanEdit = isOwner || isAdmin,
            CanDelete = isOwner || isAdmin,
            CreatedAt = tip.CreatedAt,
            Translations = !isLocked && includeAllTranslations
                ? tip.Translations.Select(x => new TipTranslationDto
                {
                    LangCode = x.LangCode,
                    Title = x.Title,
                    Content = x.Content
                }).ToList()
                : []
        };
    }
}
