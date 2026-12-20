using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace JamesThewAPI.Infrastructure.Database.Configurations;

public class AnnouncementTranslationConfiguration : IEntityTypeConfiguration<AnnouncementTranslation>
{
    public void Configure(EntityTypeBuilder<AnnouncementTranslation> builder)
    {
        builder.HasKey(x => x.Id);
    }
}
