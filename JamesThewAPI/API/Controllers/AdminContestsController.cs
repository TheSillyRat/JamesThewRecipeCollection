using JamesThewAPI.Bussiness.DTOs.Announcements;
using JamesThewAPI.Bussiness.DTOs.Contests;
using JamesThewAPI.Bussiness.Interfaces;
using Microsoft.AspNetCore.Mvc;

namespace JamesThewAPI.API.Controllers;

[ApiController]
[Route("api/v1/admin/contests")]
public class AdminContestsController(IContestAdminService contestService, ICurrentUserService currentUser)
    : ControllerBase
{
    [HttpGet]
    public async Task<ActionResult<List<ContestAdminDto>>> GetContests(
        [FromQuery] string? status = null, CancellationToken ct = default)
        => Ok(await contestService.GetContestsAsync(status, currentUser.Language, ct));

    [HttpGet("{id:int}")]
    public async Task<ActionResult<ContestAdminDto>> GetContest(int id, CancellationToken ct = default)
        => Ok(await contestService.GetContestByIdAsync(id, currentUser.Language, ct));

    [HttpPost]
    public async Task<ActionResult<ContestAdminDto>> CreateContest(
        [FromBody] UpsertContestRequestDto request, CancellationToken ct = default)
    {
        var created = await contestService.CreateContestAsync(request, currentUser.Language, ct);
        return CreatedAtAction(nameof(GetContest), new { id = created.Id }, created);
    }

    [HttpPut("{id:int}")]
    public async Task<ActionResult<ContestAdminDto>> UpdateContest(
        int id, [FromBody] UpsertContestRequestDto request, CancellationToken ct = default)
        => Ok(await contestService.UpdateContestAsync(id, request, currentUser.Language, ct));

    [HttpPatch("{id:int}/status")]
    public async Task<ActionResult<ContestAdminDto>> UpdateStatus(
        int id, [FromBody] UpdateContestStatusRequestDto request, CancellationToken ct = default)
        => Ok(await contestService.UpdateContestStatusAsync(id, request, currentUser.Language, ct));

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> DeleteContest(int id, CancellationToken ct = default)
    {
        await contestService.DeleteContestAsync(id, ct);
        return NoContent();
    }

    [HttpGet("{id:int}/entries")]
    public async Task<ActionResult<List<ContestEntryReviewDto>>> GetEntries(int id, CancellationToken ct = default)
        => Ok(await contestService.GetContestEntriesAsync(id, ct));

    [HttpPatch("{contestId:int}/entries/{entryId:int}/judge")]
    public async Task<ActionResult<ContestEntryReviewDto>> JudgeEntry(
        int contestId, int entryId, [FromBody] JudgeContestEntryRequestDto request, CancellationToken ct = default)
        => Ok(await contestService.JudgeEntryAsync(contestId, entryId, request, ct));

    [HttpPost("{id:int}/announce-winner")]
    public async Task<ActionResult<AnnouncementDto>> AnnounceWinner(
        int id, [FromBody] AnnounceWinnerRequestDto request, CancellationToken ct = default)
        => Ok(await contestService.AnnounceWinnerAsync(id, request, currentUser.Language, ct));
}
