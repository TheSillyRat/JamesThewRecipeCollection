using System.Net.Mail;
using JamesThew.Infrastructure.Persistence;
using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.DTOs.Auth;
using JamesThewAPI.Bussiness.Interfaces;
using JamesThewAPI.Domain.Entities;
using JamesThewAPI.Infrastructure.JWT;
using Microsoft.EntityFrameworkCore;

namespace JamesThewAPI.Bussiness.Services;

public class AuthService(
    ApplicationDbContext db,
    JwtTokenGenerator jwtGenerator,
    ICurrentUserService currentUser) : IAuthService
{
    public async Task<AuthResponseDto> RegisterAsync(RegisterRequestDto request, CancellationToken ct = default)
    {
        var fullName = (request.FullName ?? string.Empty).Trim();
        if (fullName.Length < 2 || fullName.Length > 150)
            throw new DomainException("Full name must be between 2 and 150 characters.");

        var email = NormalizeAndValidateEmail(request.Email);

        if (string.IsNullOrEmpty(request.Password) || request.Password.Length < 8)
            throw new DomainException("Password must be at least 8 characters long.");

        var exists = await db.Users.AnyAsync(u => u.Email.ToLower() == email, ct);
        if (exists)
            throw new ConflictException($"An account with email '{email}' already exists.");

        var user = new User
        {
            FullName = fullName,
            Email = email,
            PasswordHash = PasswordHasher.Hash(request.Password),
            PreferredLang = LanguageHelper.Normalize(request.PreferredLang),
            Role = "Member",
            IsActive = true,
            CreatedAt = DateTime.UtcNow
        };

        db.Users.Add(user);
        await db.SaveChangesAsync(ct);

        return await IssueAuthResponseAsync(user, request.DeviceInfo, ct);
    }

    public async Task<AuthResponseDto> LoginAsync(LoginRequestDto request, CancellationToken ct = default)
    {
        var email = (request.Email ?? string.Empty).Trim().ToLowerInvariant();
        if (string.IsNullOrEmpty(email) || string.IsNullOrEmpty(request.Password))
            throw new UnauthorizedAccessDomainException("Invalid email or password.");

        var user = await db.Users
            .Include(u => u.Subscriptions)
            .FirstOrDefaultAsync(u => u.Email.ToLower() == email, ct);

        if (user == null || !user.IsActive)
            throw new UnauthorizedAccessDomainException("Invalid email or password.");

        if (!PasswordHasher.Verify(request.Password, user.PasswordHash, out var needsRehash))
            throw new UnauthorizedAccessDomainException("Invalid email or password.");

        if (needsRehash)
        {
            user.PasswordHash = PasswordHasher.Hash(request.Password);
            await db.SaveChangesAsync(ct);
        }

        return await IssueAuthResponseAsync(user, request.DeviceInfo, ct);
    }

    public async Task<AuthResponseDto> RefreshAsync(RefreshTokenRequestDto request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.RefreshToken))
            throw new UnauthorizedAccessDomainException("Refresh token is required.");

        var now = DateTime.UtcNow;
        var hash = JwtTokenGenerator.HashRefreshToken(request.RefreshToken);

        var stored = await db.RefreshTokens
            .Include(rt => rt.User)
            .ThenInclude(u => u.Subscriptions)
            .FirstOrDefaultAsync(rt => rt.TokenHash == hash, ct);

        if (stored == null || stored.RevokedAt.HasValue || stored.ExpiresAt <= now || !stored.User.IsActive)
            throw new UnauthorizedAccessDomainException("Refresh token is invalid or expired.");

        stored.RevokedAt = now;
        var response = await IssueAuthResponseAsync(stored.User, request.DeviceInfo ?? stored.DeviceInfo, ct);
        return response;
    }

    public async Task LogoutAsync(LogoutRequestDto request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.RefreshToken))
            return;

        var hash = JwtTokenGenerator.HashRefreshToken(request.RefreshToken);
        var stored = await db.RefreshTokens.FirstOrDefaultAsync(rt => rt.TokenHash == hash, ct);
        if (stored != null && !stored.RevokedAt.HasValue)
        {
            stored.RevokedAt = DateTime.UtcNow;
            await db.SaveChangesAsync(ct);
        }
    }

    public async Task<AuthUserDto> GetCurrentUserAsync(CancellationToken ct = default)
    {
        var userId = currentUser.UserId
            ?? throw new UnauthorizedAccessDomainException("Sign in to access your account.");

        var user = await db.Users
            .AsNoTracking()
            .Include(u => u.Subscriptions)
            .FirstOrDefaultAsync(u => u.Id == userId && u.IsActive, ct)
            ?? throw new UnauthorizedAccessDomainException("Account not found or inactive.");

        return MapUserDto(user, DateTime.UtcNow);
    }

    private async Task<AuthResponseDto> IssueAuthResponseAsync(User user, string? deviceInfo, CancellationToken ct)
    {
        var now = DateTime.UtcNow;
        var (accessToken, accessExpires) = jwtGenerator.GenerateAccessToken(user);
        var (rawRefresh, refreshHash, refreshExpires) = jwtGenerator.GenerateRefreshToken();

        db.RefreshTokens.Add(new RefreshToken
        {
            UserId = user.Id,
            TokenHash = refreshHash,
            DeviceInfo = string.IsNullOrWhiteSpace(deviceInfo) ? null : deviceInfo.Trim()[..Math.Min(deviceInfo.Trim().Length, 200)],
            ExpiresAt = refreshExpires,
            CreatedAt = now
        });

        await db.SaveChangesAsync(ct);

        return new AuthResponseDto
        {
            AccessToken = accessToken,
            AccessTokenExpiresAt = accessExpires,
            RefreshToken = rawRefresh,
            RefreshTokenExpiresAt = refreshExpires,
            User = MapUserDto(user, now)
        };
    }

    private static AuthUserDto MapUserDto(User user, DateTime now)
    {
        var isAdmin = user.Role.Equals("Admin", StringComparison.OrdinalIgnoreCase);
        var hasActiveSub = user.Subscriptions.Any(s => s.Status == "Active" && s.EndDate > now);
        var isActiveMember = isAdmin || hasActiveSub;

        return new AuthUserDto
        {
            Id = user.Id,
            FullName = user.FullName,
            Email = user.Email,
            Role = user.Role,
            AvatarUrl = user.AvatarUrl,
            PreferredLang = user.PreferredLang,
            IsActiveMember = isActiveMember,
            Label = isAdmin ? "Admin · Chef James" : hasActiveSub ? "Active Member" : "Member"
        };
    }

    internal static string NormalizeAndValidateEmail(string? rawEmail)
    {
        var email = (rawEmail ?? string.Empty).Trim().ToLowerInvariant();
        if (string.IsNullOrEmpty(email) || email.Length > 255)
            throw new DomainException("A valid email address is required.");

        try
        {
            var addr = new MailAddress(email);
            if (!string.Equals(addr.Address, email, StringComparison.OrdinalIgnoreCase))
                throw new DomainException("A valid email address is required.");
        }
        catch (FormatException)
        {
            throw new DomainException("A valid email address is required.");
        }

        return email;
    }
}
