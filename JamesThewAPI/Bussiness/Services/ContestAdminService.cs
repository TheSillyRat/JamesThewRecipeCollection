using JamesThew.Infrastructure.Persistence;
using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.DTOs.Announcements;
using JamesThewAPI.Bussiness.DTOs.Contests;
using JamesThewAPI.Bussiness.Interfaces;
using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace JamesThewAPI.Bussiness.Services;

public class ContestAdminService(ApplicationDbContext db, ICurrentUserService currentUser) : IContestAdminService
{
    private int EnsureAdmin()
    {
        var uid = currentUser.UserId
            ?? throw new UnauthorizedAccessDomainException("Admin authentication is required.");
        if (!currentUser.IsAdmin)
            throw new ForbiddenAccessException("Admin privileges are required to manage contests and winners.");
        return uid;
    }

    public async Task<List<ContestAdminDto>> GetContestsAsync(string? statusFilter, string lang, CancellationToken ct = default)
    {
        var query = db.Contests
            .AsNoTracking()
            .Include(c => c.Creator)
            .Include(c => c.Translations)
            .Include(c => c.Entries).ThenInclude(e => e.User)
            .AsQueryable();

        if (!string.IsNullOrWhiteSpace(statusFilter) && !statusFilter.Equals("all", StringComparison.OrdinalIgnoreCase))
        {
            var normalized = ContestStateMachine.Normalize(statusFilter);
            query = query.Where(c => c.Status == normalized);
        }

        var contests = await query.ToListAsync(ct);
        var nowUtc = DateTime.UtcNow;

        return contests
            .OrderBy(c => StatusPriority(c.Status))
            .ThenByDescending(c => c.SubmissionEndAt)
            .Select(c => MapContestDto(c, lang, nowUtc))
            .ToList();
    }

    public async Task<ContestAdminDto> GetContestByIdAsync(int id, string lang, CancellationToken ct = default)
    {
        var contest = await db.Contests
            .AsNoTracking()
            .Include(c => c.Creator)
            .Include(c => c.Translations)
            .Include(c => c.Entries).ThenInclude(e => e.User)
            .FirstOrDefaultAsync(c => c.Id == id, ct)
            ?? throw new NotFoundException($"Contest #{id} was not found.");

        return MapContestDto(contest, lang, DateTime.UtcNow);
    }

    public async Task<ContestAdminDto> CreateContestAsync(UpsertContestRequestDto request, string lang, CancellationToken ct = default)
    {
        var adminId = EnsureAdmin();

        var initialStatus = ContestStateMachine.Normalize(
            string.IsNullOrWhiteSpace(request.Status) ? ContestStateMachine.Upcoming : request.Status);
        if (initialStatus is not (ContestStateMachine.Upcoming or ContestStateMachine.Open))
            throw new DomainException("New contests must start in 'Upcoming' or 'Open' status.");

        var startUtc = DateTime.SpecifyKind(request.SubmissionStartAt, DateTimeKind.Utc);
        var endUtc = DateTime.SpecifyKind(request.SubmissionEndAt, DateTimeKind.Utc);
        ContestStateMachine.ValidateDeadlines(startUtc, endUtc, initialStatus, DateTime.UtcNow, isCreate: true);

        var creator = await db.Users.FirstOrDefaultAsync(u => u.Id == adminId, ct)
            ?? throw new NotFoundException("Admin creator account was not found.");

        var contest = new Contest
        {
            EntryType = NormalizeEntryType(request.EntryType),
            Status = initialStatus,
            SubmissionStartAt = startUtc,
            SubmissionEndAt = endUtc,
            CreatedBy = creator.Id,
            Creator = creator // Populate shadow FK CreatorId
        };

        UpsertTranslation(contest, "en", request.TitleEn, request.DescriptionEn, request.PrizeInfoEn);
        if (!string.IsNullOrWhiteSpace(request.TitleVi) && !string.IsNullOrWhiteSpace(request.DescriptionVi))
            UpsertTranslation(contest, "vi", request.TitleVi, request.DescriptionVi, request.PrizeInfoVi ?? request.PrizeInfoEn);

        db.Contests.Add(contest);
        await db.SaveChangesAsync(ct);

        return await GetContestByIdAsync(contest.Id, lang, ct);
    }

    public async Task<ContestAdminDto> UpdateContestAsync(int id, UpsertContestRequestDto request, string lang, CancellationToken ct = default)
    {
        EnsureAdmin();

        var contest = await db.Contests
            .Include(c => c.Translations)
            .FirstOrDefaultAsync(c => c.Id == id, ct)
            ?? throw new NotFoundException($"Contest #{id} was not found.");

        if (contest.Status == ContestStateMachine.Announced)
            throw new DomainException("Cannot modify a contest after its winner has been officially announced.");

        var startUtc = DateTime.SpecifyKind(request.SubmissionStartAt, DateTimeKind.Utc);
        var endUtc = DateTime.SpecifyKind(request.SubmissionEndAt, DateTimeKind.Utc);
        ContestStateMachine.ValidateDeadlines(startUtc, endUtc, contest.Status, DateTime.UtcNow, isCreate: false);

        contest.EntryType = NormalizeEntryType(request.EntryType);
        contest.SubmissionStartAt = startUtc;
        contest.SubmissionEndAt = endUtc;

        UpsertTranslation(contest, "en", request.TitleEn, request.DescriptionEn, request.PrizeInfoEn);
        if (!string.IsNullOrWhiteSpace(request.TitleVi) && !string.IsNullOrWhiteSpace(request.DescriptionVi))
            UpsertTranslation(contest, "vi", request.TitleVi, request.DescriptionVi, request.PrizeInfoVi ?? request.PrizeInfoEn);

        await db.SaveChangesAsync(ct);
        return await GetContestByIdAsync(contest.Id, lang, ct);
    }

    public async Task<ContestAdminDto> UpdateContestStatusAsync(int id, UpdateContestStatusRequestDto request, string lang, CancellationToken ct = default)
    {
        EnsureAdmin();

        var contest = await db.Contests.FirstOrDefaultAsync(c => c.Id == id, ct)
            ?? throw new NotFoundException($"Contest #{id} was not found.");

        var target = ContestStateMachine.Normalize(request.Status);
        ContestStateMachine.ValidateTransition(contest.Status, target, contest.SubmissionStartAt, contest.SubmissionEndAt, DateTime.UtcNow);

        contest.Status = target;
        await db.SaveChangesAsync(ct);

        return await GetContestByIdAsync(contest.Id, lang, ct);
    }

    public async Task DeleteContestAsync(int id, CancellationToken ct = default)
    {
        EnsureAdmin();

        var contest = await db.Contests
            .Include(c => c.Translations)
            .Include(c => c.Entries)
            .FirstOrDefaultAsync(c => c.Id == id, ct)
            ?? throw new NotFoundException($"Contest #{id} was not found.");

        if (contest.Status == ContestStateMachine.Announced)
            throw new ConflictException("Announced contests are preserved in the Hall of Fame archive and cannot be deleted.");

        var announcements = await db.Announcements
            .Include(a => a.Translations)
            .Where(a => a.ContestId == id)
            .ToListAsync(ct);

        // Delete child records first because FK delete behavior is Restrict
        await using var tx = await db.Database.BeginTransactionAsync(ct);
        foreach (var ann in announcements)
            db.AnnouncementTranslations.RemoveRange(ann.Translations);

        db.Announcements.RemoveRange(announcements);
        db.ContestEntries.RemoveRange(contest.Entries);
        db.ContestTranslations.RemoveRange(contest.Translations);
        db.Contests.Remove(contest);

        await db.SaveChangesAsync(ct);
        await tx.CommitAsync(ct);
    }

    public async Task<List<ContestEntryReviewDto>> GetContestEntriesAsync(int contestId, CancellationToken ct = default)
    {
        EnsureAdmin();

        if (!await db.Contests.AnyAsync(c => c.Id == contestId, ct))
            throw new NotFoundException($"Contest #{contestId} was not found.");

        var entries = await db.ContestEntries
            .AsNoTracking()
            .Include(e => e.User)
            .Where(e => e.ContestId == contestId)
            .OrderByDescending(e => e.IsWinner)
            .ThenByDescending(e => (e.TasteScore ?? 0) + (e.CreativityScore ?? 0) + (e.PresentationScore ?? 0))
            .ThenByDescending(e => e.SubmittedAt)
            .ToListAsync(ct);

        return entries.Select(MapEntryDto).ToList();
    }

    public async Task<ContestEntryReviewDto> JudgeEntryAsync(
        int contestId, int entryId, JudgeContestEntryRequestDto request, CancellationToken ct = default)
    {
        EnsureAdmin();

        var contest = await db.Contests.FirstOrDefaultAsync(c => c.Id == contestId, ct)
            ?? throw new NotFoundException($"Contest #{contestId} was not found.");

        if (contest.Status is ContestStateMachine.Upcoming or ContestStateMachine.Cancelled or ContestStateMachine.Announced)
            throw new DomainException($"Entries cannot be judged while the contest is in '{contest.Status}' status.");

        var entry = await db.ContestEntries
            .Include(e => e.User)
            .FirstOrDefaultAsync(e => e.Id == entryId && e.ContestId == contestId, ct)
            ?? throw new NotFoundException($"Contest entry #{entryId} was not found in contest #{contestId}.");

        entry.TasteScore = request.TasteScore;
        entry.CreativityScore = request.CreativityScore;
        entry.PresentationScore = request.PresentationScore;
        entry.ChefJudgeNotes = string.IsNullOrWhiteSpace(request.ChefJudgeNotes) ? null : request.ChefJudgeNotes.Trim();

        await db.SaveChangesAsync(ct);
        return MapEntryDto(entry);
    }

    public async Task<AnnouncementDto> AnnounceWinnerAsync(
        int contestId, AnnounceWinnerRequestDto request, string lang, CancellationToken ct = default)
    {
        EnsureAdmin();

        var contest = await db.Contests
            .Include(c => c.Translations)
            .Include(c => c.Entries).ThenInclude(e => e.User)
            .FirstOrDefaultAsync(c => c.Id == contestId, ct)
            ?? throw new NotFoundException($"Contest #{contestId} was not found.");

        if (contest.Status == ContestStateMachine.Announced)
            throw new ConflictException("A winner has already been announced for this contest.");

        if (contest.Status is ContestStateMachine.Upcoming or ContestStateMachine.Cancelled)
            throw new DomainException($"Cannot publish a winner for a contest in '{contest.Status}' status.");

        var winnerEntry = contest.Entries.FirstOrDefault(e => e.Id == request.WinnerEntryId)
            ?? throw new NotFoundException($"Contest entry #{request.WinnerEntryId} does not belong to contest #{contestId}.");

        await using var tx = await db.Database.BeginTransactionAsync(ct);

        foreach (var entry in contest.Entries)
            entry.IsWinner = entry.Id == winnerEntry.Id;

        contest.Status = ContestStateMachine.Announced;

        var announcement = new Announcement
        {
            ContestId = contest.Id,
            WinnerEntryId = winnerEntry.Id,
            PublishedAt = DateTime.UtcNow
        };

        announcement.Translations.Add(new AnnouncementTranslation
        {
            LangCode = "en",
            Headline = request.HeadlineEn.Trim(),
            ChefNotes = request.ChefNotesEn.Trim()
        });

        if (!string.IsNullOrWhiteSpace(request.HeadlineVi) && !string.IsNullOrWhiteSpace(request.ChefNotesVi))
        {
            announcement.Translations.Add(new AnnouncementTranslation
            {
                LangCode = "vi",
                Headline = request.HeadlineVi.Trim(),
                ChefNotes = request.ChefNotesVi.Trim()
            });
        }

        db.Announcements.Add(announcement);
        await db.SaveChangesAsync(ct);
        await tx.CommitAsync(ct);

        var (annTr, resolvedLang, isFallback) = LanguageHelper.Resolve(announcement.Translations, t => t.LangCode, lang);
        var (contestTr, _, _) = LanguageHelper.Resolve(contest.Translations, t => t.LangCode, lang);
        var isGuest = winnerEntry.UserId == null;
        var normLang = LanguageHelper.Normalize(lang);

        return new AnnouncementDto
        {
            Id = announcement.Id,
            ContestId = contest.Id,
            ContestTitle = contestTr?.Title ?? $"Contest #{contest.Id}",
            ContestPrize = contestTr?.PrizeInfo,
            EntryType = contest.EntryType,
            WinnerEntryId = winnerEntry.Id,
            WinnerDisplayName = isGuest ? (winnerEntry.GuestName ?? "Guest Cook") : (winnerEntry.User?.FullName ?? "Member"),
            IsGuestWinner = isGuest,
            WinnerRoleLabel = isGuest
                ? (normLang == "vi" ? "Khách dự thi (Không cần tài khoản)" : "Guest Participant")
                : (normLang == "vi" ? "Thành viên JamesThew.com" : "Registered Member"),
            WinningDishTitle = winnerEntry.Title,
            WinningDishImageUrl = winnerEntry.ImageUrl,
            TotalScore = winnerEntry.TasteScore + winnerEntry.CreativityScore + winnerEntry.PresentationScore,
            Headline = annTr?.Headline ?? request.HeadlineEn.Trim(),
            ChefNotes = annTr?.ChefNotes ?? request.ChefNotesEn.Trim(),
            ResolvedLanguage = resolvedLang,
            IsFallback = isFallback,
            PublishedAt = announcement.PublishedAt
        };
    }

    private static void UpsertTranslation(Contest contest, string langCode, string title, string desc, string? prize)
    {
        var tr = contest.Translations.FirstOrDefault(t => t.LangCode.Equals(langCode, StringComparison.OrdinalIgnoreCase));
        var cleanPrize = string.IsNullOrWhiteSpace(prize) ? null : prize.Trim();

        if (tr != null)
        {
            tr.Title = title.Trim();
            tr.Description = desc.Trim();
            tr.PrizeInfo = cleanPrize;
            return;
        }

        contest.Translations.Add(new ContestTranslation
        {
            ContestId = contest.Id,
            LangCode = langCode,
            Title = title.Trim(),
            Description = desc.Trim(),
            PrizeInfo = cleanPrize
        });
    }

    private static string NormalizeEntryType(string? entryType)
        => string.Equals(entryType?.Trim(), "Tip", StringComparison.OrdinalIgnoreCase) ? "Tip" : "Recipe";

    private static int StatusPriority(string status) => status switch
    {
        ContestStateMachine.Reviewing => 0,
        ContestStateMachine.Open => 1,
        ContestStateMachine.Upcoming => 2,
        ContestStateMachine.Announced => 3,
        _ => 4
    };

    private static ContestAdminDto MapContestDto(Contest contest, string lang, DateTime nowUtc)
    {
        var (tr, resolvedLang, isFallback) = LanguageHelper.Resolve(contest.Translations, t => t.LangCode, lang);
        var winner = contest.Entries.FirstOrDefault(e => e.IsWinner);
        var scoredCount = contest.Entries.Count(e =>
            e.TasteScore.HasValue && e.CreativityScore.HasValue && e.PresentationScore.HasValue);

        return new ContestAdminDto
        {
            Id = contest.Id,
            EntryType = contest.EntryType,
            Status = contest.Status,
            SubmissionStartAt = contest.SubmissionStartAt,
            SubmissionEndAt = contest.SubmissionEndAt,
            IsDeadlinePassed = contest.SubmissionEndAt <= nowUtc,
            CreatedBy = contest.CreatedBy,
            CreatorName = contest.Creator?.FullName ?? "Chef James Thew",
            Title = tr?.Title ?? $"Contest #{contest.Id}",
            Description = tr?.Description ?? "",
            PrizeInfo = tr?.PrizeInfo,
            ResolvedLanguage = resolvedLang,
            IsFallback = isFallback,
            TotalEntries = contest.Entries.Count,
            ScoredEntries = scoredCount,
            WinnerEntryId = winner?.Id,
            WinnerName = winner == null ? null : (winner.UserId == null ? winner.GuestName : winner.User?.FullName),
            WinnerDishTitle = winner?.Title,
            AllowedNextStatuses = ContestStateMachine.GetAllowedNextStatuses(contest.Status, contest.SubmissionEndAt, nowUtc),
            Translations = contest.Translations.Select(x => new ContestTranslationDto
            {
                LangCode = x.LangCode,
                Title = x.Title,
                Description = x.Description,
                PrizeInfo = x.PrizeInfo
            }).ToList()
        };
    }

    private static ContestEntryReviewDto MapEntryDto(ContestEntry e)
    {
        var isGuest = e.UserId == null;
        return new ContestEntryReviewDto
        {
            Id = e.Id,
            ContestId = e.ContestId,
            UserId = e.UserId,
            ParticipantName = isGuest ? (e.GuestName ?? "Guest Entrant") : (e.User?.FullName ?? "Member"),
            ParticipantEmail = isGuest ? e.GuestEmail : e.User?.Email,
            ParticipantPhone = isGuest ? e.GuestPhone : e.User?.Phone,
            ParticipantRoleLabel = isGuest ? "GUEST ENTRANT" : "SITE MEMBER",
            Title = e.Title,
            IngredientsJson = e.IngredientsJson,
            StepsJson = e.StepsJson,
            TipContent = e.TipContent,
            ImageUrl = e.ImageUrl,
            TasteScore = e.TasteScore,
            CreativityScore = e.CreativityScore,
            PresentationScore = e.PresentationScore,
            ChefJudgeNotes = e.ChefJudgeNotes,
            IsWinner = e.IsWinner,
            SubmittedAt = e.SubmittedAt
        };
    }
}
