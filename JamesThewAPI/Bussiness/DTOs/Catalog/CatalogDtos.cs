namespace JamesThewAPI.Bussiness.DTOs.Catalog;

public class CategoryDto
{
    public int Id { get; set; }
    public string Slug { get; set; } = "";
    public int DisplayOrder { get; set; }
    public string Name { get; set; } = "";
    public int RecipeCount { get; set; }
}

public class RecipeCatalogItemDto
{
    public int Id { get; set; }
    public string Slug { get; set; } = "";
    public int CategoryId { get; set; }
    public string CategorySlug { get; set; } = "";
    public string CategoryName { get; set; } = "";
    public int AuthorId { get; set; }
    public string AuthorName { get; set; } = "";
    public string Title { get; set; } = "";
    public string DescriptionPreview { get; set; } = "";
    public string? ImageUrl { get; set; }
    public int BaseServings { get; set; }
    public int EstimatedMinutes { get; set; }
    public int IngredientCount { get; set; }
    public int StepCount { get; set; }
    public bool IsFree { get; set; }
    public bool IsLocked { get; set; }
    public string AccessBadge => IsFree ? "FREE" : "MEMBERS ONLY";
    public int ViewCount { get; set; }
    public string ResolvedLanguage { get; set; } = "en";
    public bool IsFallback { get; set; }
    public DateTime CreatedAt { get; set; }
}

public class RecipeDetailPreviewDto
{
    public int Id { get; set; }
    public string Slug { get; set; } = "";
    public string CategoryName { get; set; } = "";
    public string CategorySlug { get; set; } = "";
    public string AuthorName { get; set; } = "";
    public string Title { get; set; } = "";
    public string Description { get; set; } = "";
    public string? ImageUrl { get; set; }
    public int BaseServings { get; set; }
    public int EstimatedMinutes { get; set; }
    public bool IsFree { get; set; }
    public bool IsLocked { get; set; }
    public int TotalIngredientsCount { get; set; }
    public int TotalStepsCount { get; set; }
    public int ViewCount { get; set; }
    public string ResolvedLanguage { get; set; } = "en";
    public bool IsFallback { get; set; }
    public List<RecipeIngredientDto> Ingredients { get; set; } = [];
    public List<RecipeStepDto> Steps { get; set; } = [];
}

public class RecipeIngredientDto
{
    public int Id { get; set; }
    public int SortOrder { get; set; }
    public string Name { get; set; } = "";
    public decimal? QuantityMetric { get; set; }
    public string? UnitMetric { get; set; }
    public decimal? QuantityUs { get; set; }
    public string? UnitUs { get; set; }
    public bool IsScalable { get; set; }
}

public class RecipeStepDto
{
    public int Id { get; set; }
    public int StepNumber { get; set; }
    public string Instruction { get; set; } = "";
    public int TimerSeconds { get; set; }
}
