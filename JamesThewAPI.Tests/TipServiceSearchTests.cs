using JamesThew.Infrastructure.Persistence;
using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.Interfaces;
using JamesThewAPI.Bussiness.Services;
using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace JamesThewAPI.Tests;

public class TipServiceSearchTests
{
    private sealed class FakeCurrentUser(int? userId = null, bool isAdmin = false, bool hasPremium = false, string lang = "en")
        : ICurrentUserService
    {
        public int? UserId => userId;
        public string Role => isAdmin ? "Admin" : userId.HasValue ? "Member" : "Guest";
        public bool IsAuthenticated => userId.HasValue;
        public bool IsAdmin => isAdmin;
        public string Language => lang;
        public Task<bool> HasActivePremiumAccessAsync(CancellationToken ct = default) => Task.FromResult(hasPremium);
    }

    private static ApplicationDbContext CreateDb()
    {
        var options = new DbContextOptionsBuilder<ApplicationDbContext>()
            .UseInMemoryDatabase($"TipSearch_{Guid.NewGuid()}")
            .Options;
        return new ApplicationDbContext(options);
    }

    private static async Task<(User admin, User member, User other)> SeedUsersAsync(ApplicationDbContext db)
    {
        var admin = new User { Id = 1, FullName = "Chef James", Email = "admin@test.local", PasswordHash = "x", Role = "Admin" };
        var member = new User { Id = 2, FullName = "Member One", Email = "member@test.local", PasswordHash = "x", Role = "Member" };
        var other = new User { Id = 3, FullName = "Member Two", Email = "other@test.local", PasswordHash = "x", Role = "Member" };
        db.Users.AddRange(admin, member, other);
        await db.SaveChangesAsync();
        return (admin, member, other);
    }

    private static Tip MakeTip(
        int id,
        string slug,
        int authorId,
        bool isFree,
        string status,
        DateTime createdAt,
        string titleEn,
        string contentEn,
        string? titleVi = null,
        string? contentVi = null)
    {
        var translations = new List<TipTranslation>
        {
            new() { TipId = id, LangCode = "en", Title = titleEn, Content = contentEn }
        };
        if (titleVi != null)
            translations.Add(new TipTranslation { TipId = id, LangCode = "vi", Title = titleVi, Content = contentVi ?? contentEn });

        return new Tip
        {
            Id = id,
            Slug = slug,
            AuthorId = authorId,
            IsFree = isFree,
            Status = status,
            CreatedAt = createdAt,
            Translations = translations
        };
    }

    [Fact]
    public async Task EmptyQuery_PreservesCreatedAtThenIdOrder()
    {
        await using var db = CreateDb();
        var (admin, _, _) = await SeedUsersAsync(db);
        var t = new DateTime(2026, 4, 1, 0, 0, 0, DateTimeKind.Utc);

        db.Tips.AddRange(
            MakeTip(1, "t1", admin.Id, true, "Published", t, "One", "Body"),
            MakeTip(2, "t2", admin.Id, true, "Published", t, "Two", "Body"),
            MakeTip(3, "t3", admin.Id, true, "Published", t.AddMinutes(5), "Three", "Body"));
        await db.SaveChangesAsync();

        var service = new TipService(db, new FakeCurrentUser());
        var result = await service.GetTipsAsync(1, 10, "all", "", "en");

        Assert.Equal([3, 2, 1], result.Items.Select(x => x.Id).ToArray());
    }

    [Fact]
    public async Task SearchRanksAcrossPagesAndRespectsScopesAndPermissions()
    {
        await using var db = CreateDb();
        var (admin, member, other) = await SeedUsersAsync(db);
        var t1 = new DateTime(2026, 5, 1, 0, 0, 0, DateTimeKind.Utc);
        var t2 = t1.AddDays(1);

        db.Tips.AddRange(
            MakeTip(10, "exact", admin.Id, true, "Published", t1, "Blanching", "Quick dip"),
            MakeTip(20, "prefix", member.Id, true, "Published", t1, "Blanching Herbs", "Keep color"),
            MakeTip(30, "contains", other.Id, true, "Published", t2, "Fast Blanching Guide", "Ice bath"),
            MakeTip(40, "hidden-other", other.Id, true, "Hidden", t2, "Blanching Hidden", "Secret"),
            MakeTip(50, "hidden-mine", member.Id, true, "Hidden", t2, "Blanching Draft", "My note"));
        await db.SaveChangesAsync();

        var guestService = new TipService(db, new FakeCurrentUser());
        var memberService = new TipService(db, new FakeCurrentUser(userId: member.Id));
        var adminService = new TipService(db, new FakeCurrentUser(userId: admin.Id, isAdmin: true, hasPremium: true));

        await Assert.ThrowsAsync<UnauthorizedAccessDomainException>(() =>
            guestService.GetTipsAsync(1, 10, "mine", "blanching", "en"));

        // Guest sees Published only (10, 20, 30)
        var guestP1 = await guestService.GetTipsAsync(1, 2, "all", "blanching", "en");
        var guestP2 = await guestService.GetTipsAsync(2, 2, "all", "blanching", "en");
        Assert.Equal(3, guestP1.TotalCount);
        Assert.Equal([10, 20], guestP1.Items.Select(x => x.Id).ToArray());
        Assert.Equal([30], guestP2.Items.Select(x => x.Id).ToArray());

        // Community excludes admin tip #10 and Hidden tip #40
        var community = await guestService.GetTipsAsync(1, 10, "community", "blanching", "en");
        Assert.Equal([20, 30], community.Items.Select(x => x.Id).ToArray());

        // Member mine scope includes member's Published (#20, prefix 70, t1) and Hidden (#50, prefix 70, newer t2)
        var mine = await memberService.GetTipsAsync(1, 10, "mine", "blanching", "en");
        Assert.Equal([50, 20], mine.Items.Select(x => x.Id).ToArray());

        // Admin sees all including both hidden tips
        var adminAll = await adminService.GetTipsAsync(1, 10, "all", "blanching", "en");
        Assert.Equal(5, adminAll.TotalCount);
    }

    [Fact]
    public async Task LockedTipSearchOnlyMatchesSummaryPreviewForGuest_NotHiddenTailContent()
    {
        await using var db = CreateDb();
        var (admin, member, _) = await SeedUsersAsync(db);
        var t = new DateTime(2026, 6, 1, 0, 0, 0, DateTimeKind.Utc);
        var longPrefix = new string('a', 170) + " ";
        var secretKeyword = "cardamomsecret";

        db.Tips.AddRange(
            MakeTip(1, "locked-tip", admin.Id, false, "Published", t,
                "Chef Tempering Note", longPrefix + secretKeyword),
            MakeTip(2, "locked-owner", member.Id, false, "Published", t,
                "Member Tempering Note", longPrefix + secretKeyword));
        await db.SaveChangesAsync();

        var guestService = new TipService(db, new FakeCurrentUser(hasPremium: false));
        var memberService = new TipService(db, new FakeCurrentUser(userId: member.Id, hasPremium: false));
        var premiumService = new TipService(db, new FakeCurrentUser(userId: member.Id, hasPremium: true));

        // Guest cannot probe beyond the 150-char summary on either locked tip
        var guestRes = await guestService.GetTipsAsync(1, 10, "premium", secretKeyword, "en");
        Assert.Empty(guestRes.Items);

        // Non-premium owner CAN match their own tip (#2) only
        var ownerRes = await memberService.GetTipsAsync(1, 10, "premium", secretKeyword, "en");
        Assert.Equal([2], ownerRes.Items.Select(x => x.Id).ToArray());
        Assert.False(ownerRes.Items[0].IsLocked);

        // Active premium user matches both (#2 and #1 ordered by Id DESC)
        var premiumRes = await premiumService.GetTipsAsync(1, 10, "premium", secretKeyword, "en");
        Assert.Equal([2, 1], premiumRes.Items.Select(x => x.Id).ToArray());
    }
}
