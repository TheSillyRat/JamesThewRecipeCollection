using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace JamesThewAPI.Infrastructure.Database.Configurations;

public class TipTranslationConfiguration : IEntityTypeConfiguration<TipTranslation>
{
    public void Configure(EntityTypeBuilder<TipTranslation> builder)
    {
        builder.HasKey(x => x.Id);
    }
}
