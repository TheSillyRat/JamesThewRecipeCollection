using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class RecipeIngredient : BaseEntity
{
    public int RecipeId { get; set; }
    public int SortOrder { get; set; }
    public string NameEn { get; set; } = string.Empty;
    public string? NameVi { get; set; }
    public decimal? QuantityMetric { get; set; }
    public string? UnitMetric { get; set; }
    public decimal? QuantityUs { get; set; }
    public string? UnitUs { get; set; }
    public bool IsScalable { get; set; } = true;

    public Recipe Recipe { get; set; } = null!;
}
