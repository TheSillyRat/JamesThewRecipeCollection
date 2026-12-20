using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace JamesThewAPI.Infrastructure.Database.Configurations;

public class RecipeTranslationConfiguration : IEntityTypeConfiguration<RecipeTranslation>
{
    public void Configure(EntityTypeBuilder<RecipeTranslation> builder)
    {
        builder.ToTable("RecipeTranslations");
        builder.HasKey(t => t.Id);

        builder.Property(t => t.LangCode).IsRequired().HasMaxLength(5);
        builder.Property(t => t.Title).IsRequired().HasMaxLength(250);

        builder.HasIndex(t => new { t.RecipeId, t.LangCode }).IsUnique();
    }
}
