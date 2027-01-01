using JamesThew.Infrastructure.Persistence;
using JamesThewAPI.API.Middlewares;
using JamesThewAPI.Bussiness.Interfaces;
using JamesThewAPI.Bussiness.Services;
using JamesThewAPI.Infrastructure.Database;
using Microsoft.EntityFrameworkCore;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();
builder.Services.AddHttpContextAccessor();

builder.Services.AddDbContext<ApplicationDbContext>(options =>
    options.UseSqlServer(builder.Configuration.GetConnectionString("DefaultConnection")));

builder.Services.AddScoped<ICurrentUserService, CurrentUserService>();
builder.Services.AddScoped<ICatalogService, CatalogService>();
builder.Services.AddScoped<ITipService, TipService>();
builder.Services.AddScoped<IContestAdminService, ContestAdminService>();
builder.Services.AddScoped<IAnnouncementService, AnnouncementService>();
builder.Services.AddScoped<IProfileService, ProfileService>();
builder.Services.AddScoped<IFileStorageService, LocalFileStorageService>();

builder.Services.Configure<JamesThewAPI.Infrastructure.Payments.PayPalSettings>(builder.Configuration.GetSection("PayPal"));
builder.Services.AddHttpClient<IPayPalClient, JamesThewAPI.Infrastructure.Payments.PayPalClient>(client =>
{
    client.Timeout = TimeSpan.FromSeconds(15);
});
builder.Services.AddScoped<IPaymentService, PaymentService>();

builder.Services.AddCors(options =>
    options.AddPolicy("DevClients", p => p.AllowAnyOrigin().AllowAnyHeader().AllowAnyMethod()));

builder.Services.AddControllers();

var app = builder.Build();

Directory.CreateDirectory(Path.Combine(app.Environment.ContentRootPath, "wwwroot", "uploads", "seed"));

if (app.Environment.IsDevelopment())
{
    using var scope = app.Services.CreateScope();
    var db = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
    await db.Database.MigrateAsync();
    await DbSeeder.SeedAsync(db);
}

app.UseMiddleware<GlobalExceptionMiddleware>();
app.UseMiddleware<LanguageMiddleware>();

app.UseSwagger();
app.UseSwaggerUI();

app.UseCors("DevClients");
app.UseStaticFiles();
app.UseAuthorization();
app.MapControllers();

app.Run();
