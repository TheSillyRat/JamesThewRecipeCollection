using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.DTOs.Announcements;
using JamesThewAPI.Bussiness.Interfaces;
using Microsoft.AspNetCore.Mvc;

namespace JamesThewAPI.API.Controllers;

[ApiController]
[Route("api/v1/announcements")]
public class AnnouncementsController(IAnnouncementService announcementService, ICurrentUserService currentUser)
    : ControllerBase
{
    [HttpGet]
    public async Task<ActionResult<PagedResultDto<AnnouncementDto>>> GetAnnouncements(
        [FromQuery] int page = 1, [FromQuery] int pageSize = 20, CancellationToken ct = default)
        => Ok(await announcementService.GetAnnouncementsAsync(page, pageSize, currentUser.Language, ct));
}
