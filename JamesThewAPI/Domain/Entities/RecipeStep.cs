using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class RecipeStep : BaseEntity
{
    public int RecipeId { get; set; }
    public int StepNumber { get; set; }
    public string InstructionEn { get; set; } = string.Empty;
    public string? InstructionVi { get; set; }
    public int TimerSeconds { get; set; } = 0; 

    public Recipe Recipe { get; set; } = null!;
}
