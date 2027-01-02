using JamesThew.Infrastructure.Persistence;
using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.DTOs.Feedback;
using JamesThewAPI.Bussiness.Interfaces;
using JamesThewAPI.Bussiness.Services;
using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace JamesThewAPI.Tests;

public class FeedbackServiceTests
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
            .UseInMemoryDatabase($"FeedbackTests_{Guid.NewGuid()}")
            .Options);

    private static async Task SeedAsync(ApplicationDbContext db)
    {
        var admin = new User { Id = 1, FullName = "Chef James", Email = "admin@test.local", PasswordHash = "x", Role = "Admin" };
        var member = new User { Id = 2, FullName = "Minh Anh", Email = "member@test.local", PasswordHash = "x", Role = "Member" };
        var cat = new Category { Id = 1, Slug = "italian", DisplayOrder = 1 };

        db.Users.AddRange(admin, member);
        db.Categories.Add(cat);
        db.Recipes.AddRange(
            new Recipe
            {
                Id = 100,
                Slug = "cavatelli",
                CategoryId = cat.Id,
                AuthorId = admin.Id,
                Status = "Published",
                Translations = [new RecipeTranslation { RecipeId = 100, LangCode = "en", Title = "Ricotta Cavatelli", Description = "Fresh pasta" }]
            },
            new Recipe
            {
                Id = 101,
                Slug = "draft-dish",
                CategoryId = cat.Id,
                AuthorId = admin.Id,
                Status = "Hidden",
                Translations = [new RecipeTranslation { RecipeId = 101, LangCode = "en", Title = "Hidden Dish", Description = "Draft" }]
            });
        await db.SaveChangesAsync();
    }

    [Fact]
    public async Task CreateAndListRecipeFeedback_SupportsGuestAndMemberWithAccurateAggregation()
    {
        await using var db = CreateDb();
        await SeedAsync(db);

        var guestSvc = new FeedbackService(db, new FakeCurrentUser());
        var memberSvc = new FeedbackService(db, new FakeCurrentUser(userId: 2));

        // Invalid rating and short comment fail
        await Assert.ThrowsAsync<DomainException>(() => guestSvc.CreateFeedbackAsync(new CreateFeedbackRequestDto
        {
            TargetType = "Recipe",
            RecipeId = 100,
            Rating = 6,
            Comment = "Awesome pasta dish!",
            GuestName = "Guest One",
            GuestEmail = "g1@test.local"
        }, "en"));

        await Assert.ThrowsAsync<DomainException>(() => memberSvc.CreateFeedbackAsync(new CreateFeedbackRequestDto
        {
            TargetType = "Recipe",
            RecipeId = 100,
            Rating = 5,
            Comment = "Ok"
        }, "en"));

        // Hidden recipe rejected
        await Assert.ThrowsAsync<NotFoundException>(() => memberSvc.CreateFeedbackAsync(new CreateFeedbackRequestDto
        {
            TargetType = "Recipe",
            RecipeId = 101,
            Rating = 4,
            Comment = "Looks tasty!"
        }, "en"));

        var g = await guestSvc.CreateFeedbackAsync(new CreateFeedbackRequestDto
        {
            TargetType = "Recipe",
            RecipeId = 100,
            Rating = 4,
            Comment = "Very comforting sauce and clear instructions.",
            GuestName = "Lan Guest",
            GuestEmail = "lan@test.local"
        }, "en");
        Assert.True(g.IsGuest);
        Assert.Null(g.UserId);
        Assert.Null(g.AuthorEmail); // public response omits email

        var m = await memberSvc.CreateFeedbackAsync(new CreateFeedbackRequestDto
        {
            TargetType = "Recipe",
            RecipeId = 100,
            Rating = 5,
            Comment = "Best weekend pasta recipe I have made."
        }, "en");
        Assert.False(m.IsGuest);
        Assert.Equal(2, m.UserId);

        var page = await guestSvc.GetRecipeFeedbackAsync(100, 1, 10, "en");
        Assert.Equal(2, page.Summary.TotalCount);
        Assert.Equal(4.5, page.Summary.AverageRating);
        Assert.Equal(1, page.Summary.RatingBreakdown[5]);
        Assert.Equal(1, page.Summary.RatingBreakdown[4]);
        Assert.Equal(2, page.Page.Items.Count);
    }

    [Fact]
    public async Task SiteFeedback_ForcesNullRecipeIdAndSupportsGuest()
    {
        await using var db = CreateDb();
        await SeedAsync(db);

        var guestSvc = new FeedbackService(db, new FakeCurrentUser());
        var created = await guestSvc.CreateFeedbackAsync(new CreateFeedbackRequestDto
        {
            TargetType = "Site",
            RecipeId = 100, // should be ignored/cleared for Site feedback
            Rating = 5,
            Comment = "Clean design and easy to switch languages.",
            GuestName = "Thu Ha",
            GuestEmail = "thuha@test.local"
        }, "en");

        Assert.Equal("Site", created.TargetType);
        Assert.Null(created.RecipeId);
        Assert.True(created.IsGuest);
    }
}
