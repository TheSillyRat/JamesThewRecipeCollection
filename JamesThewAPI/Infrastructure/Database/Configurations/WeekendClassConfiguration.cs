using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace JamesThewAPI.Infrastructure.Database.Configurations;

public class WeekendClassConfiguration : IEntityTypeConfiguration<WeekendClass>
{
    public void Configure(EntityTypeBuilder<WeekendClass> builder)
    {
        builder.HasKey(x => x.Id);
    }
}
