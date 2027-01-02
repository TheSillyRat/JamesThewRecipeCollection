using JamesThew.Infrastructure.Persistence;
using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.DTOs.Contests;
using JamesThewAPI.Bussiness.Interfaces;
using JamesThewAPI.Bussiness.Services;
using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace JamesThewAPI.Tests;

public class ContestUserServiceTests
{
    private sealed class FakeCurrentUser(int? userId = null, bool isAdmin = false) : ICurrentUserService
    {
        public int? UserId => userId;
        public string Role => isAdmin ? "Admin" : userId.HasValue ? "Member" : "Guest";
        public string Language => "en";
        public bool IsAuthenticated => userId.HasValue;
        public bool IsAdmin => isAdmin;
        public Task<bool> HasActivePremiumAccessAsync(CancellationToken ct = default) => Task.FromResult(false);
    }

    private static ApplicationDbContext CreateDb() =>
        new(new DbContextOptionsBuilder<ApplicationDbContext>()
            .UseInMemoryDatabase($"ContestUserTests_{Guid.NewGuid()}")
            .Options);

    private static async Task SeedContestsAsync(ApplicationDbContext db)
    {
        var admin = new User { Id = 1, FullName = "Chef James", Email = "admin@test.local", PasswordHash = "x", Role = "Admin" };
        var member = new User { Id = 2, FullName = "Minh Anh", Email = "member@test.local", PasswordHash = "x", Role = "Member" };
        var now = DateTime.UtcNow;

        db.Users.AddRange(admin, member);
        db.Contests.AddRange(
            new Contest
            {
                Id = 10,
                EntryType = "Recipe",
                Status = "Open",
                SubmissionStartAt = now.AddDays(-2),
                SubmissionEndAt = now.AddDays(5),
                CreatedBy = admin.Id,
                Creator = admin,
                Translations = [new ContestTranslation { ContestId = 10, LangCode = "en", Title = "Open Recipe Contest", Description = "Cook something great." }]
            },
            new Contest
            {
                Id = 20,
                EntryType = "Tip",
                Status = "Open",
                SubmissionStartAt = now.AddDays(-1),
                SubmissionEndAt = now.AddDays(7),
                CreatedBy = admin.Id,
                Creator = admin,
                Translations = [new ContestTranslation { ContestId = 20, LangCode = "en", Title = "Open Tip Contest", Description = "Share a tip." }]
            },
            new Contest
            {
                Id = 30,
                EntryType = "Recipe",
                Status = "Upcoming",
                SubmissionStartAt = now.AddDays(3),
                SubmissionEndAt = now.AddDays(10),
                CreatedBy = admin.Id,
                Creator = admin,
                Translations = [new ContestTranslation { ContestId = 30, LangCode = "en", Title = "Upcoming Contest", Description = "Soon." }]
            },
            new Contest
            {
                Id = 40,
                EntryType = "Recipe",
                Status = "Open",
                SubmissionStartAt = now.AddDays(-10),
                SubmissionEndAt = now.AddDays(-1),
                CreatedBy = admin.Id,
                Creator = admin,
                Translations = [new ContestTranslation { ContestId = 40, LangCode = "en", Title = "Expired Contest", Description = "Past deadline." }]
            });
        await db.SaveChangesAsync();
    }

    [Fact]
    public async Task ListAndDeadlineValidation_MarksCanSubmitAccurately()
    {
        await using var db = CreateDb();
        await SeedContestsAsync(db);

        var service = new ContestUserService(db, new FakeCurrentUser());
        var list = await service.GetContestsAsync("all", "en");

        Assert.Equal(4, list.Count);
        Assert.True(list.Single(c => c.Id == 10).CanSubmit);
        Assert.True(list.Single(c => c.Id == 20).CanSubmit);
        Assert.False(list.Single(c => c.Id == 30).CanSubmit);
        Assert.False(list.Single(c => c.Id == 40).CanSubmit);

        // Submitting to upcoming or expired contest fails
        await Assert.ThrowsAsync<DomainException>(() => service.SubmitEntryAsync(30, new SubmitContestEntryRequestDto
        {
            Title = "Early Dish",
            Ingredients = ["Salt"],
            Steps = ["Cook"],
            GuestName = "Guest",
            GuestEmail = "guest@test.local"
        }, "en"));

        await Assert.ThrowsAsync<DomainException>(() => service.SubmitEntryAsync(40, new SubmitContestEntryRequestDto
        {
            Title = "Late Dish",
            Ingredients = ["Salt"],
            Steps = ["Cook"],
            GuestName = "Guest",
            GuestEmail = "guest@test.local"
        }, "en"));
    }

    [Fact]
    public async Task GuestRecipeEntry_ValidatesFieldsAndPreventsDuplicateEmail()
    {
        await using var db = CreateDb();
        await SeedContestsAsync(db);
        var guestService = new ContestUserService(db, new FakeCurrentUser());

        // Missing guest name/email rejected
        await Assert.ThrowsAsync<DomainException>(() => guestService.SubmitEntryAsync(10, new SubmitContestEntryRequestDto
        {
            Title = "Lemongrass Soup",
            Ingredients = ["Lemongrass"],
            Steps = ["Simmer"]
        }, "en"));

        // Missing recipe steps rejected
        await Assert.ThrowsAsync<DomainException>(() => guestService.SubmitEntryAsync(10, new SubmitContestEntryRequestDto
        {
            Title = "Lemongrass Soup",
            Ingredients = ["Lemongrass"],
            Steps = [],
            GuestName = "Lan Pham",
            GuestEmail = "lan@test.local"
        }, "en"));

        var created = await guestService.SubmitEntryAsync(10, new SubmitContestEntryRequestDto
        {
            Title = "Lemongrass Soup",
            Ingredients = ["Lemongrass", "Lime leaves"],
            Steps = ["Boil stock", "Serve hot"],
            GuestName = "Lan Pham",
            GuestEmail = "LAN@TEST.LOCAL",
            GuestPhone = "0901234567"
        }, "en");

        Assert.True(created.IsGuest);
        Assert.Equal("Lan Pham", created.ParticipantName);
        Assert.Equal(2, created.Ingredients.Count);
        Assert.Equal(2, created.Steps.Count);

        // Duplicate normalized email rejected with 409
        await Assert.ThrowsAsync<ConflictException>(() => guestService.SubmitEntryAsync(10, new SubmitContestEntryRequestDto
        {
            Title = "Second Attempt",
            Ingredients = ["Salt"],
            Steps = ["Mix"],
            GuestName = "Lan Pham",
            GuestEmail = "lan@test.local"
        }, "en"));

        // Guest cannot access my-entries
        await Assert.ThrowsAsync<UnauthorizedAccessDomainException>(() => guestService.GetMyEntriesAsync("en"));
    }

    [Fact]
    public async Task MemberTipEntry_ValidatesLengthPreventsDuplicateAndAppearsInMyEntries()
    {
        await using var db = CreateDb();
        await SeedContestsAsync(db);
        var memberService = new ContestUserService(db, new FakeCurrentUser(userId: 2));

        await Assert.ThrowsAsync<DomainException>(() => memberService.SubmitEntryAsync(20, new SubmitContestEntryRequestDto
        {
            Title = "Short Tip",
            TipContent = "Too short"
        }, "en"));

        var created = await memberService.SubmitEntryAsync(20, new SubmitContestEntryRequestDto
        {
            Title = "Salt Onions Early",
            TipContent = "Add a pinch of salt right as onions hit warm olive oil so moisture draws out evenly."
        }, "en");

        Assert.False(created.IsGuest);
        Assert.Equal("Minh Anh", created.ParticipantName);
        Assert.Empty(created.Ingredients);
        Assert.NotNull(created.TipContent);

        await Assert.ThrowsAsync<ConflictException>(() => memberService.SubmitEntryAsync(20, new SubmitContestEntryRequestDto
        {
            Title = "Duplicate Tip",
            TipContent = "Trying to submit a second tip entry to the exact same open contest."
        }, "en"));

        var mine = await memberService.GetMyEntriesAsync("en");
        Assert.Single(mine);
        Assert.Equal(created.Id, mine[0].Id);
    }
}
