using System.Security.Claims;
using JamesThew.Infrastructure.Persistence;
using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.Interfaces;
using JamesThewAPI.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace JamesThewAPI.Bussiness.Services;

public class CurrentUserService(
    IHttpContextAccessor httpContextAccessor,
    ApplicationDbContext db,
    IHostEnvironment env) : ICurrentUserService
{
    private User? _loadedUser;
    private bool _userLoaded;

    private User? GetUser()
    {
        if (_userLoaded) return _loadedUser;
        _userLoaded = true;

        var ctx = httpContextAccessor.HttpContext;
        if (ctx == null) return null;

        int? resolvedId = null;
        var idClaim = ctx.User.FindFirst(ClaimTypes.NameIdentifier)?.Value ?? ctx.User.FindFirst("sub")?.Value;

        if (int.TryParse(idClaim, out var jwtId))
        {
            resolvedId = jwtId;
        }
        else if (env.IsDevelopment() &&
                 ctx.Request.Headers.TryGetValue("X-Dev-User-Id", out var devHeader) &&
                 int.TryParse(devHeader.FirstOrDefault(), out var devId))
        {
            resolvedId = devId;
        }

        if (resolvedId.HasValue)
            _loadedUser = db.Users.AsNoTracking().FirstOrDefault(u => u.Id == resolvedId.Value && u.IsActive);

        return _loadedUser;
    }

    public int? UserId => GetUser()?.Id;
    public string Role => GetUser()?.Role ?? "Guest";
    public bool IsAuthenticated => GetUser() != null;
    public bool IsAdmin => Role.Equals("Admin", StringComparison.OrdinalIgnoreCase);

    public string Language
    {
        get
        {
            var ctx = httpContextAccessor.HttpContext;
            if (ctx?.Items.TryGetValue("Lang", out var langObj) == true && langObj is string lang)
                return lang;

            return LanguageHelper.Normalize(ctx?.Request.Headers.AcceptLanguage.FirstOrDefault());
        }
    }

    public async Task<bool> HasActivePremiumAccessAsync(CancellationToken ct = default)
    {
        var user = GetUser();
        if (user == null) return false;
        if (user.Role.Equals("Admin", StringComparison.OrdinalIgnoreCase)) return true;

        var now = DateTime.UtcNow;
        return await db.Subscriptions
            .AsNoTracking()
            .AnyAsync(s => s.UserId == user.Id && s.Status == "Active" && s.EndDate > now, ct);
    }
}
