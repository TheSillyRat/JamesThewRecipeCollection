using JamesThew.Infrastructure.Persistence;
using JamesThewAPI.Bussiness.Interfaces;
using JamesThewAPI.Bussiness.Services;
using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace JamesThewAPI.Tests;

public class CatalogServiceSearchTests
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
            .UseInMemoryDatabase($"CatalogSearch_{Guid.NewGuid()}")
            .Options;
        return new ApplicationDbContext(options);
    }

    private static async Task<(Category mains, Category soups, User author)> SeedBaseAsync(ApplicationDbContext db)
    {
        var author = new User { Id = 1, FullName = "Chef James", Email = "james@test.local", PasswordHash = "x", Role = "Admin" };
        var mains = new Category
        {
            Id = 1,
            Slug = "mains",
            DisplayOrder = 1,
            Translations = [new CategoryTranslation { Id = 1, CategoryId = 1, LangCode = "en", Name = "Mains" }]
        };
        var soups = new Category
        {
            Id = 2,
            Slug = "soups",
            DisplayOrder = 2,
            Translations = [new CategoryTranslation { Id = 2, CategoryId = 2, LangCode = "en", Name = "Soups" }]
        };

        db.Users.Add(author);
        db.Categories.AddRange(mains, soups);
        await db.SaveChangesAsync();
        return (mains, soups, author);
    }

    private static Recipe MakeRecipe(
        int id,
        string slug,
        int categoryId,
        int authorId,
        bool isFree,
        string status,
        DateTime createdAt,
        string titleEn,
        string descEn,
        string? titleVi = null,
        string? descVi = null,
        params (string En, string? Vi)[] ingredients)
    {
        var translations = new List<RecipeTranslation>
        {
            new() { RecipeId = id, LangCode = "en", Title = titleEn, Description = descEn }
        };
        if (titleVi != null)
        {
            translations.Add(new RecipeTranslation { RecipeId = id, LangCode = "vi", Title = titleVi, Description = descVi ?? descEn });
        }

        var recipeIngredients = ingredients
            .Select((ing, idx) => new RecipeIngredient
            {
                RecipeId = id,
                SortOrder = idx + 1,
                NameEn = ing.En,
                NameVi = ing.Vi
            })
            .ToList();

        return new Recipe
        {
            Id = id,
            Slug = slug,
            CategoryId = categoryId,
            AuthorId = authorId,
            IsFree = isFree,
            Status = status,
            CreatedAt = createdAt,
            Translations = translations,
            Ingredients = recipeIngredients,
            Steps = [new RecipeStep { RecipeId = id, StepNumber = 1, InstructionEn = "Cook it." }]
        };
    }

    [Fact]
    public async Task EmptyOrWhitespaceQuery_PreservesDefaultCreatedAtThenIdOrder()
    {
        await using var db = CreateDb();
        var (mains, _, author) = await SeedBaseAsync(db);
        var baseTime = new DateTime(2026, 1, 1, 0, 0, 0, DateTimeKind.Utc);

        db.Recipes.AddRange(
            MakeRecipe(1, "r1", mains.Id, author.Id, true, "Published", baseTime, "Alpha", "desc"),
            MakeRecipe(2, "r2", mains.Id, author.Id, true, "Published", baseTime, "Beta", "desc"),
            MakeRecipe(3, "r3", mains.Id, author.Id, true, "Published", baseTime.AddHours(1), "Gamma", "desc"));
        await db.SaveChangesAsync();

        var service = new CatalogService(db, new FakeCurrentUser());
        var result = await service.GetRecipesCatalogAsync(1, 10, null, null, "   ", "en");

        Assert.Equal([3, 2, 1], result.Items.Select(x => x.Id).ToArray());
        Assert.Equal(3, result.TotalCount);
    }

    [Fact]
    public async Task SearchRanksAcrossEntireDatasetBeforePaginating_AndBreaksTiesByDateThenId()
    {
        await using var db = CreateDb();
        var (mains, _, author) = await SeedBaseAsync(db);
        var t1 = new DateTime(2026, 1, 1, 0, 0, 0, DateTimeKind.Utc);
        var t2 = t1.AddDays(1);

        // Expected ranking for "risotto":
        // Id 10: Exact "Risotto" (100)
        // Id 20: Prefix "Risotto Milanese" (70) - newer t2
        // Id 30: Prefix "Risotto Funghi" (70) - older t1
        // Id 40: Contains "Chef Risotto" (40) - t1, higher Id
        // Id 50: Contains "Baked Risotto" (40) - t1, lower Id (Wait: 40 vs 50 -> Id 50 > Id 40)
        // Id 60: Fuzzy "Truffle Risoto" (20)
        // Id 70: Unrelated "Pasta" (0) -> excluded
        db.Recipes.AddRange(
            MakeRecipe(70, "pasta", mains.Id, author.Id, true, "Published", t2.AddDays(10), "Pasta", "No match"),
            MakeRecipe(60, "fuzzy", mains.Id, author.Id, true, "Published", t2.AddDays(5), "Truffle Risoto", "Creamy grain"),
            MakeRecipe(40, "contains-a", mains.Id, author.Id, true, "Published", t1, "Chef Risotto", "No bonus"),
            MakeRecipe(50, "contains-b", mains.Id, author.Id, true, "Published", t1, "Baked Risotto", "No bonus"),
            MakeRecipe(30, "prefix-old", mains.Id, author.Id, true, "Published", t1, "Risotto Funghi", "Wild mushroom"),
            MakeRecipe(20, "prefix-new", mains.Id, author.Id, true, "Published", t2, "Risotto Milanese", "Saffron"),
            MakeRecipe(10, "exact", mains.Id, author.Id, true, "Published", t1, "Risotto", "Base dish"));
        await db.SaveChangesAsync();

        var service = new CatalogService(db, new FakeCurrentUser());
        var page1 = await service.GetRecipesCatalogAsync(1, 2, null, null, "risotto", "en");
        var page2 = await service.GetRecipesCatalogAsync(2, 2, null, null, "risotto", "en");
        var page3 = await service.GetRecipesCatalogAsync(3, 2, null, null, "risotto", "en");
        var page4 = await service.GetRecipesCatalogAsync(4, 2, null, null, "risotto", "en");

        Assert.Equal(6, page1.TotalCount);
        Assert.Equal([10, 20], page1.Items.Select(x => x.Id).ToArray());
        Assert.Equal([30, 50], page2.Items.Select(x => x.Id).ToArray());
        Assert.Equal([40, 60], page3.Items.Select(x => x.Id).ToArray());
        Assert.Empty(page4.Items);
        Assert.Equal(6, page4.TotalCount);
    }

    [Fact]
    public async Task SearchNormalizesVietnameseDiacriticsAndPreservesOriginalDisplayText()
    {
        await using var db = CreateDb();
        var (mains, soups, author) = await SeedBaseAsync(db);
        var t = new DateTime(2026, 2, 1, 0, 0, 0, DateTimeKind.Utc);

        db.Recipes.AddRange(
            MakeRecipe(1, "dau-phu", mains.Id, author.Id, true, "Published", t,
                "Crispy Tofu", "Pan-seared tofu", "Đậu phụ sốt cà", "Đậu phụ giòn"),
            MakeRecipe(2, "pho-bo", soups.Id, author.Id, true, "Published", t,
                "Beef Noodle Soup", "Classic broth", "Phở bò tái", "Nước dùng thanh"));
        await db.SaveChangesAsync();

        var service = new CatalogService(db, new FakeCurrentUser(lang: "vi"));
        var tofu = await service.GetRecipesCatalogAsync(1, 10, null, null, "  dau   phu ", "vi");

        Assert.Single(tofu.Items);
        Assert.Equal("Đậu phụ sốt cà", tofu.Items[0].Title);
        Assert.Equal("Đậu phụ giòn", tofu.Items[0].DescriptionPreview);
    }

    [Fact]
    public async Task SearchRespectsCategoryAccessStatusFiltersAndLockedIngredientsPolicy()
    {
        await using var db = CreateDb();
        var (mains, soups, author) = await SeedBaseAsync(db);
        var t = new DateTime(2026, 3, 1, 0, 0, 0, DateTimeKind.Utc);

        db.Recipes.AddRange(
            MakeRecipe(1, "hidden-saffron", mains.Id, author.Id, true, "Hidden", t,
                "Saffron Secret", "Hidden dish", ingredients: [("Saffron", "Nhụy hoa nghệ tây")]),
            MakeRecipe(2, "locked-saffron", mains.Id, author.Id, false, "Published", t,
                "Hotel Duck Breast", "Glazed duck", ingredients:
                [
                    ("Duck breast", "Ức vịt"),
                    ("Honey", "Mật ong"),
                    ("Saffron threads", "Nhụy hoa nghệ tây")
                ]),
            MakeRecipe(3, "locked-visible-ing", mains.Id, author.Id, false, "Published", t,
                "Hotel Risotto", "Creamy rice", ingredients:
                [
                    ("Arborio rice", "Gạo Arborio"),
                    ("Saffron threads", "Nhụy hoa nghệ tây")
                ]),
            MakeRecipe(4, "free-soup-saffron", soups.Id, author.Id, true, "Published", t,
                "Golden Broth", "Light soup", ingredients: [("Saffron", "Nhụy hoa nghệ tây")]));
        await db.SaveChangesAsync();

        var guestService = new CatalogService(db, new FakeCurrentUser(hasPremium: false));
        var premiumService = new CatalogService(db, new FakeCurrentUser(hasPremium: true));

        // Guest cannot probe ingredient #3 on locked recipe #2, and Hidden recipe #1 is excluded.
        // Guest sees #3 (saffron at index 2 of locked recipe) and #4 (free soup).
        var guestAll = await guestService.GetRecipesCatalogAsync(1, 10, null, null, "saffron", "en");
        Assert.Equal([4, 3], guestAll.Items.Select(x => x.Id).ToArray());
        Assert.True(guestAll.Items.Single(x => x.Id == 3).IsLocked);

        // Premium user CAN match ingredient #3 on recipe #2.
        var premiumMains = await premiumService.GetRecipesCatalogAsync(1, 10, "mains", "premium", "saffron", "en");
        Assert.Equal([3, 2], premiumMains.Items.Select(x => x.Id).ToArray());
        Assert.All(premiumMains.Items, x => Assert.False(x.IsLocked));

        // Free filter with category filter
        var freeSoups = await guestService.GetRecipesCatalogAsync(1, 10, "soups", "free", "saffron", "en");
        Assert.Equal([4], freeSoups.Items.Select(x => x.Id).ToArray());
    }
}
