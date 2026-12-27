using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.DTOs.Tips;
using JamesThewAPI.Bussiness.Interfaces;
using Microsoft.AspNetCore.Mvc;

namespace JamesThewAPI.API.Controllers;

[ApiController]
[Route("api/v1/tips")]
public class TipsController(ITipService tipService, ICurrentUserService currentUser) : ControllerBase
{
    [HttpGet]
    public async Task<ActionResult<PagedResultDto<TipDto>>> GetTips(
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 10,
        [FromQuery] string? scope = "all",
        [FromQuery] string? q = null,
        CancellationToken ct = default)
        => Ok(await tipService.GetTipsAsync(page, pageSize, scope, q, currentUser.Language, ct));

    [HttpGet("{idOrSlug}")]
    public async Task<ActionResult<TipDto>> GetTip(string idOrSlug, CancellationToken ct = default)
        => Ok(await tipService.GetTipByIdOrSlugAsync(idOrSlug, currentUser.Language, ct));

    [HttpPost]
    public async Task<ActionResult<TipDto>> CreateTip(
        [FromBody] UpsertTipRequestDto request, CancellationToken ct = default)
    {
        var created = await tipService.CreateTipAsync(request, currentUser.Language, ct);
        return CreatedAtAction(nameof(GetTip), new { idOrSlug = created.Id }, created);
    }

    [HttpPut("{id:int}")]
    public async Task<ActionResult<TipDto>> UpdateTip(
        int id, [FromBody] UpsertTipRequestDto request, CancellationToken ct = default)
        => Ok(await tipService.UpdateTipAsync(id, request, currentUser.Language, ct));

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> DeleteTip(int id, CancellationToken ct = default)
    {
        await tipService.DeleteTipAsync(id, ct);
        return NoContent();
    }
}
