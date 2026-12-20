using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace JamesThewAPI.Infrastructure.Database.Configurations;

public class PaymentTransactionConfiguration : IEntityTypeConfiguration<PaymentTransaction>
{
    public void Configure(EntityTypeBuilder<PaymentTransaction> builder)
    {
        builder.ToTable("PaymentTransactions");
        builder.HasKey(p => p.Id);

        builder.Property(p => p.AmountUsd).HasPrecision(10, 2);
        builder.Property(p => p.AmountVnd).HasPrecision(18, 0);
        builder.Property(p => p.ReceiptCode).IsRequired().HasMaxLength(50);
        builder.HasIndex(p => p.ReceiptCode).IsUnique();

        builder.HasOne(p => p.User)
            .WithMany()
            .HasForeignKey(p => p.UserId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasOne(p => p.Subscription)
            .WithMany(s => s.Transactions)
            .HasForeignKey(p => p.SubscriptionId)
            .OnDelete(DeleteBehavior.Restrict);
    }
}
