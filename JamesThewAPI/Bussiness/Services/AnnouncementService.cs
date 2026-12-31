using JamesThew.Infrastructure.Persistence;
using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.DTOs.Announcements;
using JamesThewAPI.Bussiness.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace JamesThewAPI.Bussiness.Services;

public class AnnouncementService(ApplicationDbContext db) : IAnnouncementService
{
    public async Task<PagedResultDto<AnnouncementDto>> GetAnnouncementsAsync(
        int page, int pageSize, string lang, CancellationToken ct = default)
    {
        page = Math.Max(1, page);
        pageSize = Math.Clamp(pageSize, 1, 50);
        var normLang = LanguageHelper.Normalize(lang);

        var query = db.Announcements
            .AsNoTracking()
            .OrderByDescending(a => a.PublishedAt)
            .ThenByDescending(a => a.Id);

        var totalCount = await query.CountAsync(ct);

        var announcements = await query
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Include(a => a.Translations)
            .Include(a => a.Contest).ThenInclude(c => c.Translations)
            .Include(a => a.WinnerEntry).ThenInclude(e => e.User)
            .ToListAsync(ct);

        var items = announcements.Select(a =>
        {
            var (annTr, resolvedLang, isFallback) = LanguageHelper.Resolve(a.Translations, t => t.LangCode, normLang);
            var (contestTr, _, _) = LanguageHelper.Resolve(a.Contest.Translations, t => t.LangCode, normLang);
            var entry = a.WinnerEntry;
            var isGuest = entry.UserId == null;

            return new AnnouncementDto
            {
                Id = a.Id,
                ContestId = a.ContestId,
                ContestTitle = contestTr?.Title ?? $"Contest #{a.ContestId}",
                ContestPrize = contestTr?.PrizeInfo,
                EntryType = a.Contest.EntryType,
                WinnerEntryId = a.WinnerEntryId,
                WinnerDisplayName = isGuest ? (entry.GuestName ?? "Guest Cook") : (entry.User?.FullName ?? "Member"),
                IsGuestWinner = isGuest,
                WinnerRoleLabel = isGuest
                    ? (normLang == "vi" ? "Khách dự thi (Không cần tài khoản thành viên)" : "Guest Participant (No prior membership)")
                    : (normLang == "vi" ? "Thành viên JamesThew.com" : "Registered Member"),
                WinningDishTitle = entry.Title,
                WinningDishImageUrl = entry.ImageUrl,
                TotalScore = entry.TasteScore + entry.CreativityScore + entry.PresentationScore,
                Headline = annTr?.Headline ?? entry.Title,
                ChefNotes = annTr?.ChefNotes ?? "",
                ResolvedLanguage = resolvedLang,
                IsFallback = isFallback,
                PublishedAt = a.PublishedAt
            };
        }).ToList();

        return new PagedResultDto<AnnouncementDto>
        {
            Items = items,
            Page = page,
            PageSize = pageSize,
            TotalCount = totalCount
        };
    }
}
