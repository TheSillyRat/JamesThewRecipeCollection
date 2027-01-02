using JamesThew.Infrastructure.Persistence;
using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.DTOs.Auth;
using JamesThewAPI.Bussiness.Interfaces;
using JamesThewAPI.Bussiness.Services;
using JamesThewAPI.Domain.Entities;
using JamesThewAPI.Infrastructure.JWT;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Xunit;

namespace JamesThewAPI.Tests;

public class AuthServiceTests
{
    private sealed class FakeCurrentUser(int? userId = null, bool isAdmin = false) : ICurrentUserService
    {
        public int? UserId => userId;
        public string Role => isAdmin ? "Admin" : userId.HasValue ? "Member" : "Guest";
        public string Language => "en";
        public bool IsAuthenticated => userId.HasValue;
        public bool IsAdmin => isAdmin;
        public Task<bool> HasActivePremiumAccessAsync(CancellationToken ct = default) => Task.FromResult(false);
    }

    private static ApplicationDbContext CreateDb() =>
        new(new DbContextOptionsBuilder<ApplicationDbContext>()
            .UseInMemoryDatabase($"AuthTests_{Guid.NewGuid()}")
            .Options);

    private static JwtTokenGenerator CreateJwt() =>
        new(Options.Create(new JwtOptions
        {
            Issuer = "JamesThewAPI-Test",
            Audience = "JamesThewClients-Test",
            SecretKey = "UnitTest_Jwt_Signing_Key_Must_Be_At_Least_32_Bytes_Long!",
            AccessTokenMinutes = 30,
            RefreshTokenDays = 7
        }));

    [Fact]
    public async Task Register_CreatesMemberWithPbkdf2HashAndRejectsDuplicateOrWeakPassword()
    {
        await using var db = CreateDb();
        var service = new AuthService(db, CreateJwt(), new FakeCurrentUser());

        await Assert.ThrowsAsync<DomainException>(() => service.RegisterAsync(new RegisterRequestDto
        {
            FullName = "New Chef",
            Email = "new@test.local",
            Password = "short"
        }));

        var registered = await service.RegisterAsync(new RegisterRequestDto
        {
            FullName = "  Minh Tai  ",
            Email = "TAI@TEST.LOCAL",
            Password = "StrongPassword123!",
            PreferredLang = "vi"
        });

        Assert.Equal("Member", registered.User.Role);
        Assert.Equal("tai@test.local", registered.User.Email);
        Assert.Equal("Minh Tai", registered.User.FullName);
        Assert.Equal("vi", registered.User.PreferredLang);
        Assert.False(string.IsNullOrWhiteSpace(registered.AccessToken));
        Assert.False(string.IsNullOrWhiteSpace(registered.RefreshToken));

        var savedUser = await db.Users.SingleAsync(u => u.Id == registered.User.Id);
        Assert.StartsWith("pbkdf2_sha256$", savedUser.PasswordHash);

        await Assert.ThrowsAsync<ConflictException>(() => service.RegisterAsync(new RegisterRequestDto
        {
            FullName = "Duplicate",
            Email = "tai@test.local",
            Password = "AnotherPassword123!"
        }));
    }

    [Fact]
    public async Task Login_VerifiesLegacySha256AndUpgradesHashAutomatically()
    {
        await using var db = CreateDb();
        var legacyHash = PasswordHasher.HashLegacySha256("Member123!");
        db.Users.Add(new User
        {
            Id = 1,
            FullName = "Legacy Member",
            Email = "legacy@test.local",
            PasswordHash = legacyHash,
            Role = "Member",
            IsActive = true
        });
        await db.SaveChangesAsync();

        var service = new AuthService(db, CreateJwt(), new FakeCurrentUser());

        await Assert.ThrowsAsync<UnauthorizedAccessDomainException>(() => service.LoginAsync(new LoginRequestDto
        {
            Email = "legacy@test.local",
            Password = "WrongPassword!"
        }));

        var res = await service.LoginAsync(new LoginRequestDto
        {
            Email = "LEGACY@test.local",
            Password = "Member123!"
        });

        Assert.Equal("legacy@test.local", res.User.Email);
        Assert.False(string.IsNullOrWhiteSpace(res.AccessToken));

        var upgraded = await db.Users.SingleAsync(u => u.Id == 1);
        Assert.StartsWith("pbkdf2_sha256$", upgraded.PasswordHash);
        Assert.NotEqual(legacyHash, upgraded.PasswordHash);

        // Second login works with upgraded PBKDF2 hash
        var second = await service.LoginAsync(new LoginRequestDto
        {
            Email = "legacy@test.local",
            Password = "Member123!"
        });
        Assert.Equal(1, second.User.Id);
    }

    [Fact]
    public async Task Refresh_RotatesTokenAndRejectsReusedOrLoggedOutToken()
    {
        await using var db = CreateDb();
        var service = new AuthService(db, CreateJwt(), new FakeCurrentUser());

        var reg = await service.RegisterAsync(new RegisterRequestDto
        {
            FullName = "Token Tester",
            Email = "token@test.local",
            Password = "Password123!"
        });

        var refreshed = await service.RefreshAsync(new RefreshTokenRequestDto
        {
            RefreshToken = reg.RefreshToken
        });

        Assert.NotEqual(reg.RefreshToken, refreshed.RefreshToken);

        // Reusing old rotated token must fail
        await Assert.ThrowsAsync<UnauthorizedAccessDomainException>(() => service.RefreshAsync(new RefreshTokenRequestDto
        {
            RefreshToken = reg.RefreshToken
        }));

        // Logout revokes current token
        await service.LogoutAsync(new LogoutRequestDto { RefreshToken = refreshed.RefreshToken });
        await Assert.ThrowsAsync<UnauthorizedAccessDomainException>(() => service.RefreshAsync(new RefreshTokenRequestDto
        {
            RefreshToken = refreshed.RefreshToken
        }));
    }
}
