using System.Text.Json;
using JamesThew.Infrastructure.Persistence;
using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.DTOs.Contests;
using JamesThewAPI.Bussiness.Interfaces;
using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace JamesThewAPI.Bussiness.Services;

public class ContestUserService(ApplicationDbContext db, ICurrentUserService currentUser) : IContestUserService
{
    public async Task<List<PublicContestDto>> GetContestsAsync(
        string? statusFilter, string lang, CancellationToken ct = default)
    {
        var query = db.Contests
            .AsNoTracking()
            .Include(c => c.Translations)
            .Include(c => c.Entries)
            .AsQueryable();

        if (!string.IsNullOrWhiteSpace(statusFilter) && !statusFilter.Equals("all", StringComparison.OrdinalIgnoreCase))
        {
            var normalized = ContestStateMachine.Normalize(statusFilter);
            query = query.Where(c => c.Status == normalized);
        }
        else
        {
            query = query.Where(c => c.Status != ContestStateMachine.Cancelled);
        }

        var contests = await query.ToListAsync(ct);
        var contestIds = contests.Select(c => c.Id).ToList();

        var announcements = await db.Announcements
            .AsNoTracking()
            .Where(a => contestIds.Contains(a.ContestId))
            .Include(a => a.Translations)
            .Include(a => a.WinnerEntry).ThenInclude(e => e.User)
            .ToListAsync(ct);

        var announcementByContest = announcements
            .GroupBy(a => a.ContestId)
            .ToDictionary(g => g.Key, g => g.OrderByDescending(x => x.PublishedAt).First());

        var nowUtc = DateTime.UtcNow;
        var uid = currentUser.UserId;

        return contests
            .OrderBy(c => StatusPriority(c.Status))
            .ThenByDescending(c => c.SubmissionEndAt)
            .Select(c => MapPublicContest(c, announcementByContest.GetValueOrDefault(c.Id), lang, nowUtc, uid))
            .ToList();
    }

    public async Task<PublicContestDto> GetContestByIdAsync(int id, string lang, CancellationToken ct = default)
    {
        var contest = await db.Contests
            .AsNoTracking()
            .Include(c => c.Translations)
            .Include(c => c.Entries)
            .FirstOrDefaultAsync(c => c.Id == id && c.Status != ContestStateMachine.Cancelled, ct)
            ?? throw new NotFoundException($"Contest #{id} was not found.");

        var announcement = await db.Announcements
            .AsNoTracking()
            .Where(a => a.ContestId == contest.Id)
            .Include(a => a.Translations)
            .Include(a => a.WinnerEntry).ThenInclude(e => e.User)
            .OrderByDescending(a => a.PublishedAt)
            .FirstOrDefaultAsync(ct);

        return MapPublicContest(contest, announcement, lang, DateTime.UtcNow, currentUser.UserId);
    }

    public async Task<ContestEntryPublicDto> SubmitEntryAsync(
        int contestId, SubmitContestEntryRequestDto request, string lang, CancellationToken ct = default)
    {
        var contest = await db.Contests
            .Include(c => c.Translations)
            .FirstOrDefaultAsync(c => c.Id == contestId && c.Status != ContestStateMachine.Cancelled, ct)
            ?? throw new NotFoundException($"Contest #{contestId} was not found.");

        var nowUtc = DateTime.UtcNow;
        if (!string.Equals(contest.Status, ContestStateMachine.Open, StringComparison.OrdinalIgnoreCase))
            throw new DomainException($"This contest is currently '{contest.Status}' and is not accepting entries.");

        if (nowUtc < contest.SubmissionStartAt)
            throw new DomainException("This contest has not opened for submissions yet.");

        if (nowUtc > contest.SubmissionEndAt)
            throw new DomainException("The submission deadline for this contest has passed.");

        var title = (request.Title ?? string.Empty).Trim();
        if (title.Length < 3 || title.Length > 200)
            throw new DomainException("Entry title must be between 3 and 200 characters.");

        int? userId = currentUser.UserId;
        string? guestName = null;
        string? guestEmail = null;
        string? guestPhone = null;

        if (userId.HasValue)
        {
            var duplicate = await db.ContestEntries.AnyAsync(
                e => e.ContestId == contestId && e.UserId == userId.Value, ct);
            if (duplicate)
                throw new ConflictException("You have already submitted an entry for this contest.");
        }
        else
        {
            guestName = (request.GuestName ?? string.Empty).Trim();
            if (guestName.Length < 2 || guestName.Length > 120)
                throw new DomainException("Guest name must be between 2 and 120 characters.");

            guestEmail = AuthService.NormalizeAndValidateEmail(request.GuestEmail);

            if (!string.IsNullOrWhiteSpace(request.GuestPhone))
            {
                guestPhone = request.GuestPhone.Trim();
                if (guestPhone.Length > 30)
                    throw new DomainException("Phone number must be 30 characters or fewer.");
            }

            var duplicateGuest = await db.ContestEntries.AnyAsync(
                e => e.ContestId == contestId
                     && e.UserId == null
                     && e.GuestEmail != null
                     && e.GuestEmail.ToLower() == guestEmail, ct);
            if (duplicateGuest)
                throw new ConflictException($"An entry with email '{guestEmail}' has already been submitted for this contest.");
        }

        string? ingredientsJson = null;
        string? stepsJson = null;
        string? tipContent = null;

        if (contest.EntryType.Equals("Recipe", StringComparison.OrdinalIgnoreCase))
        {
            var ingredients = (request.Ingredients ?? [])
                .Select(x => (x ?? string.Empty).Trim())
                .Where(x => x.Length > 0)
                .ToList();
            var steps = (request.Steps ?? [])
                .Select(x => (x ?? string.Empty).Trim())
                .Where(x => x.Length > 0)
                .ToList();

            if (ingredients.Count == 0)
                throw new DomainException("Recipe entries require at least one ingredient.");
            if (steps.Count == 0)
                throw new DomainException("Recipe entries require at least one cooking step.");

            ingredientsJson = JsonSerializer.Serialize(ingredients);
            stepsJson = JsonSerializer.Serialize(steps);
        }
        else
        {
            tipContent = (request.TipContent ?? string.Empty).Trim();
            if (tipContent.Length < 20)
                throw new DomainException("Cooking tip content must be at least 20 characters.");
        }

        var entry = new ContestEntry
        {
            ContestId = contest.Id,
            UserId = userId,
            GuestName = guestName,
            GuestEmail = guestEmail,
            GuestPhone = guestPhone,
            Title = title,
            IngredientsJson = ingredientsJson,
            StepsJson = stepsJson,
            TipContent = tipContent,
            ImageUrl = string.IsNullOrWhiteSpace(request.ImageUrl) ? null : request.ImageUrl.Trim(),
            IsWinner = false,
            SubmittedAt = nowUtc
        };

        db.ContestEntries.Add(entry);
        await db.SaveChangesAsync(ct);

        string? userName = null;
        if (userId.HasValue)
        {
            userName = await db.Users
                .AsNoTracking()
                .Where(u => u.Id == userId.Value)
                .Select(u => u.FullName)
                .FirstOrDefaultAsync(ct);
        }

        var (contestTr, _, _) = LanguageHelper.Resolve(contest.Translations, t => t.LangCode, lang);
        return MapEntryDto(entry, contestTr?.Title ?? $"Contest #{contest.Id}", contest.EntryType, userName);
    }

    public async Task<List<ContestEntryPublicDto>> GetMyEntriesAsync(string lang, CancellationToken ct = default)
    {
        var userId = currentUser.UserId
            ?? throw new UnauthorizedAccessDomainException("Sign in to view your submitted contest entries.");

        var entries = await db.ContestEntries
            .AsNoTracking()
            .Where(e => e.UserId == userId)
            .Include(e => e.Contest).ThenInclude(c => c.Translations)
            .Include(e => e.User)
            .OrderByDescending(e => e.SubmittedAt)
            .ThenByDescending(e => e.Id)
            .ToListAsync(ct);

        return entries.Select(e =>
        {
            var (contestTr, _, _) = LanguageHelper.Resolve(e.Contest.Translations, t => t.LangCode, lang);
            return MapEntryDto(e, contestTr?.Title ?? $"Contest #{e.ContestId}", e.Contest.EntryType, e.User?.FullName);
        }).ToList();
    }

    private static int StatusPriority(string status) => status.ToLowerInvariant() switch
    {
        "open" => 0,
        "upcoming" => 1,
        "reviewing" => 2,
        "announced" => 3,
        _ => 4
    };

    private static PublicContestDto MapPublicContest(
        Contest contest, Announcement? announcement, string lang, DateTime nowUtc, int? currentUserId)
    {
        var (tr, resolvedLang, isFallback) = LanguageHelper.Resolve(contest.Translations, t => t.LangCode, lang);
        var canSubmit = string.Equals(contest.Status, ContestStateMachine.Open, StringComparison.OrdinalIgnoreCase)
                        && nowUtc >= contest.SubmissionStartAt
                        && nowUtc <= contest.SubmissionEndAt;

        ContestWinnerSummaryDto? winnerSummary = null;
        if (announcement != null)
        {
            var (annTr, _, _) = LanguageHelper.Resolve(announcement.Translations, t => t.LangCode, lang);
            var win = announcement.WinnerEntry;
            var totalScore = win.TasteScore.HasValue && win.CreativityScore.HasValue && win.PresentationScore.HasValue
                ? win.TasteScore.Value + win.CreativityScore.Value + win.PresentationScore.Value
                : (int?)null;

            winnerSummary = new ContestWinnerSummaryDto
            {
                WinnerEntryId = win.Id,
                WinnerDisplayName = win.User != null ? win.User.FullName : (win.GuestName ?? "Guest Participant"),
                IsGuestWinner = win.UserId == null,
                WinningDishTitle = win.Title,
                Headline = annTr?.Headline ?? "Winner Announced",
                ChefNotes = annTr?.ChefNotes ?? string.Empty,
                TotalScore = totalScore,
                PublishedAt = announcement.PublishedAt
            };
        }

        return new PublicContestDto
        {
            Id = contest.Id,
            EntryType = contest.EntryType,
            Status = contest.Status,
            SubmissionStartAt = contest.SubmissionStartAt,
            SubmissionEndAt = contest.SubmissionEndAt,
            Title = tr?.Title ?? $"Contest #{contest.Id}",
            Description = tr?.Description ?? string.Empty,
            PrizeInfo = tr?.PrizeInfo,
            EntryCount = contest.Entries.Count,
            CanSubmit = canSubmit,
            HasUserSubmitted = currentUserId.HasValue && contest.Entries.Any(e => e.UserId == currentUserId.Value),
            ResolvedLanguage = resolvedLang,
            IsFallback = isFallback,
            WinnerAnnouncement = winnerSummary
        };
    }

    private static ContestEntryPublicDto MapEntryDto(
        ContestEntry entry, string contestTitle, string entryType, string? memberName) => new()
    {
        Id = entry.Id,
        ContestId = entry.ContestId,
        ContestTitle = contestTitle,
        EntryType = entryType,
        Title = entry.Title,
        ParticipantName = memberName ?? entry.GuestName ?? "Guest Participant",
        IsGuest = entry.UserId == null,
        Ingredients = ParseStringList(entry.IngredientsJson),
        Steps = ParseStringList(entry.StepsJson),
        TipContent = entry.TipContent,
        ImageUrl = entry.ImageUrl,
        TasteScore = entry.TasteScore,
        CreativityScore = entry.CreativityScore,
        PresentationScore = entry.PresentationScore,
        ChefJudgeNotes = entry.ChefJudgeNotes,
        IsWinner = entry.IsWinner,
        SubmittedAt = entry.SubmittedAt
    };

    private static List<string> ParseStringList(string? json)
    {
        if (string.IsNullOrWhiteSpace(json))
            return [];
        try
        {
            return JsonSerializer.Deserialize<List<string>>(json) ?? [];
        }
        catch (JsonException)
        {
            return [];
        }
    }
}
