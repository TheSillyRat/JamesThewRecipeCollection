using JamesThew.Infrastructure.Persistence;
using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.DTOs.Catalog;
using JamesThewAPI.Bussiness.Interfaces;
using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace JamesThewAPI.Bussiness.Services;

public class CatalogService(ApplicationDbContext db, ICurrentUserService currentUser) : ICatalogService
{
    public async Task<List<CategoryDto>> GetCategoriesAsync(string lang, CancellationToken ct = default)
    {
        var categories = await db.Categories
            .AsNoTracking()
            .Include(c => c.Translations)
            .Include(c => c.Recipes)
            .OrderBy(c => c.DisplayOrder)
            .ToListAsync(ct);

        return categories.Select(c =>
        {
            var (tr, _, _) = LanguageHelper.Resolve(c.Translations, t => t.LangCode, lang);
            return new CategoryDto
            {
                Id = c.Id,
                Slug = c.Slug,
                DisplayOrder = c.DisplayOrder,
                Name = tr?.Name ?? c.Slug,
                RecipeCount = c.Recipes.Count(r => r.Status == "Published")
            };
        }).ToList();
    }

    public async Task<PagedResultDto<RecipeCatalogItemDto>> GetRecipesCatalogAsync(
        int page, int pageSize, string? categorySlug, string? accessFilter,
        string? searchQuery, string lang, CancellationToken ct = default)
    {
        page = Math.Max(1, page);
        pageSize = Math.Clamp(pageSize, 1, 50);

        var hasPremium = await currentUser.HasActivePremiumAccessAsync(ct);
        var query = db.Recipes.AsNoTracking().Where(r => r.Status == "Published");

        if (!string.IsNullOrWhiteSpace(categorySlug) && !categorySlug.Equals("all", StringComparison.OrdinalIgnoreCase))
        {
            var slugNorm = categorySlug.Trim().ToLowerInvariant();
            query = query.Where(r => r.Category.Slug.ToLower() == slugNorm);
        }

        switch (accessFilter?.Trim().ToLowerInvariant())
        {
            case "free":
                query = query.Where(r => r.IsFree);
                break;
            case "premium" or "paid" or "members-only":
                query = query.Where(r => !r.IsFree);
                break;
        }

        var normalizedQuery = SearchRelevanceScorer.Normalize(searchQuery);
        int totalCount;
        List<Recipe> recipes;

        if (string.IsNullOrEmpty(normalizedQuery))
        {
            totalCount = await query.CountAsync(ct);
            recipes = await query
                .OrderByDescending(r => r.CreatedAt)
                .ThenByDescending(r => r.Id)
                .Skip((page - 1) * pageSize)
                .Take(pageSize)
                .Include(r => r.Category).ThenInclude(c => c.Translations)
                .Include(r => r.Author)
                .Include(r => r.Translations)
                .Include(r => r.Ingredients)
                .Include(r => r.Steps)
                .ToListAsync(ct);
        }
        else
        {
            // Project only fields required for scoring so locked ingredients and heavy includes are avoided.
            var candidates = await query
                .Select(r => new
                {
                    r.Id,
                    r.CreatedAt,
                    r.IsFree,
                    Translations = r.Translations.Select(t => new { t.Title, t.Description }).ToList(),
                    Ingredients = r.Ingredients
                        .OrderBy(i => i.SortOrder)
                        .Select(i => new { i.NameEn, i.NameVi })
                        .ToList()
                })
                .ToListAsync(ct);

            var ranked = candidates
                .Select(c =>
                {
                    var isLocked = !c.IsFree && !hasPremium;
                    var visibleIngredients = (isLocked ? c.Ingredients.Take(2) : c.Ingredients)
                        .SelectMany(i => new string?[] { i.NameEn, i.NameVi });
                    var score = SearchRelevanceScorer.ScoreRecipe(
                        normalizedQuery,
                        c.Translations.Select(t => t.Title),
                        c.Translations.Select(t => t.Description),
                        visibleIngredients);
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
                return new PagedResultDto<RecipeCatalogItemDto>
                {
                    Items = [],
                    Page = page,
                    PageSize = pageSize,
                    TotalCount = totalCount
                };
            }

            var loaded = await db.Recipes
                .AsNoTracking()
                .Where(r => pageIds.Contains(r.Id))
                .Include(r => r.Category).ThenInclude(c => c.Translations)
                .Include(r => r.Author)
                .Include(r => r.Translations)
                .Include(r => r.Ingredients)
                .Include(r => r.Steps)
                .ToListAsync(ct);

            var byId = loaded.ToDictionary(r => r.Id);
            recipes = pageIds
                .Where(id => byId.ContainsKey(id))
                .Select(id => byId[id])
                .ToList();
        }

        var items = recipes.Select(r =>
        {
            var (tr, resolvedLang, isFallback) = LanguageHelper.Resolve(r.Translations, t => t.LangCode, lang);
            var (catTr, _, _) = LanguageHelper.Resolve(r.Category.Translations, t => t.LangCode, lang);
            var desc = tr?.Description ?? "";

            return new RecipeCatalogItemDto
            {
                Id = r.Id,
                Slug = r.Slug,
                CategoryId = r.CategoryId,
                CategorySlug = r.Category.Slug,
                CategoryName = catTr?.Name ?? r.Category.Slug,
                AuthorId = r.AuthorId,
                AuthorName = r.Author.FullName,
                Title = tr?.Title ?? r.Slug,
                DescriptionPreview = desc.Length > 140 ? desc[..137].TrimEnd() + "..." : desc,
                ImageUrl = r.ImageUrl,
                BaseServings = r.BaseServings,
                EstimatedMinutes = EstimateMinutes(r.Steps),
                IngredientCount = r.Ingredients.Count,
                StepCount = r.Steps.Count,
                IsFree = r.IsFree,
                IsLocked = !r.IsFree && !hasPremium,
                ViewCount = r.ViewCount,
                ResolvedLanguage = resolvedLang,
                IsFallback = isFallback,
                CreatedAt = r.CreatedAt
            };
        }).ToList();

        return new PagedResultDto<RecipeCatalogItemDto>
        {
            Items = items,
            Page = page,
            PageSize = pageSize,
            TotalCount = totalCount
        };
    }

    public async Task<RecipeDetailPreviewDto> GetRecipeDetailAsync(string idOrSlug, string lang, CancellationToken ct = default)
    {
        var query = db.Recipes
            .Include(r => r.Category).ThenInclude(c => c.Translations)
            .Include(r => r.Author)
            .Include(r => r.Translations)
            .Include(r => r.Ingredients)
            .Include(r => r.Steps);

        var recipe = int.TryParse(idOrSlug, out var id)
            ? await query.FirstOrDefaultAsync(r => r.Id == id, ct)
            : await query.FirstOrDefaultAsync(r => r.Slug == idOrSlug, ct);

        if (recipe == null || recipe.Status != "Published")
            throw new NotFoundException($"Recipe '{idOrSlug}' was not found.");

        var hasPremium = await currentUser.HasActivePremiumAccessAsync(ct);
        var isLocked = !recipe.IsFree && !hasPremium;
        var normLang = LanguageHelper.Normalize(lang);

        if (!isLocked)
        {
            recipe.ViewCount += 1;
            await db.SaveChangesAsync(ct);
        }

        var (tr, resolvedLang, isFallback) = LanguageHelper.Resolve(recipe.Translations, t => t.LangCode, normLang);
        var (catTr, _, _) = LanguageHelper.Resolve(recipe.Category.Translations, t => t.LangCode, normLang);

        var orderedIngredients = recipe.Ingredients.OrderBy(i => i.SortOrder).ToList();
        var visibleIngredients = isLocked ? orderedIngredients.Take(2) : orderedIngredients;

        return new RecipeDetailPreviewDto
        {
            Id = recipe.Id,
            Slug = recipe.Slug,
            CategoryName = catTr?.Name ?? recipe.Category.Slug,
            CategorySlug = recipe.Category.Slug,
            AuthorName = recipe.Author.FullName,
            Title = tr?.Title ?? recipe.Slug,
            Description = tr?.Description ?? "",
            ImageUrl = recipe.ImageUrl,
            BaseServings = recipe.BaseServings,
            EstimatedMinutes = EstimateMinutes(recipe.Steps),
            IsFree = recipe.IsFree,
            IsLocked = isLocked,
            TotalIngredientsCount = orderedIngredients.Count,
            TotalStepsCount = recipe.Steps.Count,
            ViewCount = recipe.ViewCount,
            ResolvedLanguage = resolvedLang,
            IsFallback = isFallback,
            Ingredients = visibleIngredients.Select(i => new RecipeIngredientDto
            {
                Id = i.Id,
                SortOrder = i.SortOrder,
                Name = normLang == "vi" && !string.IsNullOrWhiteSpace(i.NameVi) ? i.NameVi : i.NameEn,
                QuantityMetric = i.QuantityMetric,
                UnitMetric = i.UnitMetric,
                QuantityUs = i.QuantityUs,
                UnitUs = i.UnitUs,
                IsScalable = i.IsScalable
            }).ToList(),
            Steps = isLocked
                ? []
                : recipe.Steps.OrderBy(s => s.StepNumber).Select(s => new RecipeStepDto
                {
                    Id = s.Id,
                    StepNumber = s.StepNumber,
                    Instruction = normLang == "vi" && !string.IsNullOrWhiteSpace(s.InstructionVi) ? s.InstructionVi : s.InstructionEn,
                    TimerSeconds = s.TimerSeconds
                }).ToList()
        };
    }

    private static int EstimateMinutes(ICollection<RecipeStep> steps)
    {
        var timerMinutes = (int)Math.Ceiling(steps.Sum(s => s.TimerSeconds) / 60.0);
        return timerMinutes > 0 ? timerMinutes + 15 : Math.Max(15, steps.Count * 8 + 10);
    }
}
