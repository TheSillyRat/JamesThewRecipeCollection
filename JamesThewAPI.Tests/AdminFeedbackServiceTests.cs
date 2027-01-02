using JamesThew.Infrastructure.Persistence;
using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.DTOs.Feedback;
using JamesThewAPI.Bussiness.Interfaces;
using JamesThewAPI.Bussiness.Services;
using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace JamesThewAPI.Tests;

public class AdminFeedbackServiceTests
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
            .UseInMemoryDatabase($"AdminFeedbackTests_{Guid.NewGuid()}")
            .Options);

    private static async Task SeedAsync(ApplicationDbContext db)
    {
        var admin = new User { Id = 1, FullName = "Chef James", Email = "admin@test.local", PasswordHash = "x", Role = "Admin" };
        var member = new User { Id = 2, FullName = "Minh Anh", Email = "member@test.local", PasswordHash = "x", Role = "Member" };
        var cat = new Category { Id = 1, Slug = "mains", DisplayOrder = 1 };
        var recipe = new Recipe
        {
            Id = 10,
            Slug = "duck",
            CategoryId = cat.Id,
            AuthorId = admin.Id,
            Status = "Published",
            Translations = [new RecipeTranslation { RecipeId = 10, LangCode = "en", Title = "Duck Breast", Description = "Crisp skin" }]
        };

        db.Users.AddRange(admin, member);
        db.Categories.Add(cat);
        db.Recipes.Add(recipe);
        db.Feedbacks.AddRange(
            new Feedback
            {
                Id = 1,
                TargetType = "Recipe",
                RecipeId = 10,
                UserId = 2,
                Rating = 5,
                Comment = "Crispy skin turned out perfect.",
                CreatedAt = DateTime.UtcNow.AddDays(-1)
            },
            new Feedback
            {
                Id = 2,
                TargetType = "Recipe",
                RecipeId = 10,
                GuestName = "Guest A",
                GuestEmail = "ga@test.local",
                Rating = 3,
                Comment = "Sauce was slightly sweet for me.",
                ChefReply = "Try adding a splash of dry vinegar.",
                RepliedAt = DateTime.UtcNow,
                CreatedAt = DateTime.UtcNow.AddDays(-2)
            },
            new Feedback
            {
                Id = 3,
                TargetType = "Site",
                GuestName = "Guest B",
                GuestEmail = "gb@test.local",
                Rating = 4,
                Comment = "Mobile navigation is clear and fast.",
                CreatedAt = DateTime.UtcNow.AddDays(-3)
            });
        await db.SaveChangesAsync();
    }

    [Fact]
    public async Task NonAdmin_IsRejectedOnAllAdminFeedbackEndpoints()
    {
        await using var db = CreateDb();
        await SeedAsync(db);

        var memberSvc = new FeedbackService(db, new FakeCurrentUser(userId: 2, isAdmin: false));
        await Assert.ThrowsAsync<ForbiddenAccessException>(() =>
            memberSvc.GetAdminFeedbackAsync("all", null, null, "all", null, 1, 10, "en"));
        await Assert.ThrowsAsync<ForbiddenAccessException>(() =>
            memberSvc.GetAdminFeedbackSummaryAsync("all", null));
        await Assert.ThrowsAsync<ForbiddenAccessException>(() =>
            memberSvc.ReplyFeedbackAsync(1, new ReplyFeedbackRequestDto { ChefReply = "Thanks" }, "en"));
        await Assert.ThrowsAsync<ForbiddenAccessException>(() =>
            memberSvc.DeleteFeedbackAsync(1));
    }

    [Fact]
    public async Task Admin_FiltersAggregatesRepliesAndDeletesFeedback()
    {
        await using var db = CreateDb();
        await SeedAsync(db);

        var adminSvc = new FeedbackService(db, new FakeCurrentUser(userId: 1, isAdmin: true));

        var summary = await adminSvc.GetAdminFeedbackSummaryAsync("all", null);
        Assert.Equal(3, summary.TotalCount);
        Assert.Equal(2, summary.RecipeFeedbackCount);
        Assert.Equal(1, summary.SiteFeedbackCount);
        Assert.Equal(2, summary.UnrepliedCount);
        Assert.Equal(4.0, summary.AverageRating);
        Assert.Equal(1, summary.RatingBreakdown[5]);
        Assert.Equal(1, summary.RatingBreakdown[4]);
        Assert.Equal(1, summary.RatingBreakdown[3]);

        var recipeOnly = await adminSvc.GetAdminFeedbackAsync("recipe", 10, null, "unreplied", null, 1, 10, "en");
        Assert.Single(recipeOnly.Items);
        Assert.Equal(1, recipeOnly.Items[0].Id);
        Assert.Equal("member@test.local", recipeOnly.Items[0].AuthorEmail);

        var siteOnly = await adminSvc.GetAdminFeedbackAsync("site", null, 4, "all", null, 1, 10, "en");
        Assert.Single(siteOnly.Items);
        Assert.Equal(3, siteOnly.Items[0].Id);

        var replied = await adminSvc.ReplyFeedbackAsync(1, new ReplyFeedbackRequestDto
        {
            ChefReply = "Thank you for sharing your result!"
        }, "en");
        Assert.Equal("Thank you for sharing your result!", replied.ChefReply);
        Assert.NotNull(replied.RepliedAt);

        await adminSvc.DeleteFeedbackAsync(3);
        var afterDelete = await adminSvc.GetAdminFeedbackSummaryAsync("all", null);
        Assert.Equal(2, afterDelete.TotalCount);
        Assert.Equal(0, afterDelete.SiteFeedbackCount);
    }
}
