using JamesThew.Infrastructure.Persistence;
using JamesThewAPI.Bussiness.DTOs.DevAuth;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace JamesThewAPI.API.Controllers;

[ApiController]
[Route("api/v1/dev-auth")]
public class DevAuthController(ApplicationDbContext db, IHostEnvironment env) : ControllerBase
{
    [HttpGet("personas")]
    public async Task<ActionResult<List<DevPersonaDto>>> GetPersonas(CancellationToken ct)
    {
        if (!env.IsDevelopment()) return NotFound();

        var now = DateTime.UtcNow;
        var users = await db.Users
            .AsNoTracking()
            .Where(u => u.IsActive)
            .Include(u => u.Subscriptions)
            .OrderBy(u => u.Id)
            .ToListAsync(ct);

        var result = users.Select(u =>
        {
            var isAdmin = u.Role.Equals("Admin", StringComparison.OrdinalIgnoreCase);
            var hasActiveSub = u.Subscriptions.Any(s => s.Status == "Active" && s.EndDate > now);

            return new DevPersonaDto
            {
                Id = u.Id,
                FullName = u.FullName,
                Email = u.Email,
                Role = u.Role,
                AvatarUrl = u.AvatarUrl,
                PreferredLang = u.PreferredLang,
                IsActiveMember = isAdmin || hasActiveSub,
                Label = isAdmin ? "Admin · Chef James" : hasActiveSub ? "Active Member" : "Expired Member"
            };
        }).ToList();

        return Ok(result);
    }
}
