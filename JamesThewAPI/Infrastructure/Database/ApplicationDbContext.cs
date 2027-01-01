using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;
using System.Reflection;
using System.Linq;

namespace JamesThew.Infrastructure.Persistence;

public class ApplicationDbContext : DbContext
{
    public ApplicationDbContext(DbContextOptions<ApplicationDbContext> options)
        : base(options) { }

    public DbSet<User> Users => Set<User>();
    public DbSet<RefreshToken> RefreshTokens => Set<RefreshToken>();

    public DbSet<SubscriptionPlan> SubscriptionPlans => Set<SubscriptionPlan>();
    public DbSet<Subscription> Subscriptions => Set<Subscription>();
    public DbSet<PaymentTransaction> PaymentTransactions => Set<PaymentTransaction>();

    public DbSet<Category> Categories => Set<Category>();
    public DbSet<CategoryTranslation> CategoryTranslations => Set<CategoryTranslation>();
    public DbSet<Recipe> Recipes => Set<Recipe>();
    public DbSet<RecipeTranslation> RecipeTranslations => Set<RecipeTranslation>();
    public DbSet<RecipeIngredient> RecipeIngredients => Set<RecipeIngredient>();
    public DbSet<RecipeStep> RecipeSteps => Set<RecipeStep>();

    public DbSet<Tip> Tips => Set<Tip>();
    public DbSet<TipTranslation> TipTranslations => Set<TipTranslation>();

    public DbSet<Contest> Contests => Set<Contest>();
    public DbSet<ContestTranslation> ContestTranslations => Set<ContestTranslation>();
    public DbSet<ContestEntry> ContestEntries => Set<ContestEntry>();
    public DbSet<Announcement> Announcements => Set<Announcement>();
    public DbSet<AnnouncementTranslation> AnnouncementTranslations => Set<AnnouncementTranslation>();

    public DbSet<Feedback> Feedbacks => Set<Feedback>();
    public DbSet<Bookmark> Bookmarks => Set<Bookmark>();
    public DbSet<ShoppingListItem> ShoppingListItems => Set<ShoppingListItem>();

    // 7. FAQ
    public DbSet<Faq> Faqs => Set<Faq>();
    public DbSet<FaqTranslation> FaqTranslations => Set<FaqTranslation>();

    public DbSet<WeekendClass> WeekendClasses => Set<WeekendClass>();
    public DbSet<ClassRegistration> ClassRegistrations => Set<ClassRegistration>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        modelBuilder.ApplyConfigurationsFromAssembly(Assembly.GetExecutingAssembly());

        foreach (var property in modelBuilder.Model.GetEntityTypes()
            .SelectMany(t => t.GetProperties())
            .Where(p => p.ClrType == typeof(DateTime) || p.ClrType == typeof(DateTime?)))
        {
            property.SetColumnType("datetime2");
        }
        foreach (var foreignKey in modelBuilder.Model.GetEntityTypes()
        .SelectMany(e => e.GetForeignKeys()))
        {
            foreignKey.DeleteBehavior = DeleteBehavior.Restrict;
        }

        modelBuilder.Entity<PaymentTransaction>()
            .HasIndex(p => p.PayPalOrderId)
            .IsUnique()
            .HasFilter("[PayPalOrderId] IS NOT NULL");
    }
}