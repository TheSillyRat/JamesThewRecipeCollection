using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace JamesThewAPI.Infrastructure.Database.Configurations;

public class ContestTranslationConfiguration : IEntityTypeConfiguration<ContestTranslation>
{
    public void Configure(EntityTypeBuilder<ContestTranslation> builder)
    {
        builder.HasKey(x => x.Id);
    }
}
