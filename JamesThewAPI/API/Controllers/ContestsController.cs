using JamesThewAPI.Bussiness.DTOs.Contests;
using JamesThewAPI.Bussiness.Interfaces;
using Microsoft.AspNetCore.Mvc;

namespace JamesThewAPI.API.Controllers;

[ApiController]
[Route("api/v1/contests")]
public class ContestsController(IContestUserService contestService, ICurrentUserService currentUser)
    : ControllerBase
{
    [HttpGet]
    public async Task<ActionResult<List<PublicContestDto>>> GetContests(
        [FromQuery] string? status = "all", CancellationToken ct = default)
        => Ok(await contestService.GetContestsAsync(status, currentUser.Language, ct));

    [HttpGet("my-entries")]
    public async Task<ActionResult<List<ContestEntryPublicDto>>> GetMyEntries(CancellationToken ct = default)
        => Ok(await contestService.GetMyEntriesAsync(currentUser.Language, ct));

    [HttpGet("{id:int}")]
    public async Task<ActionResult<PublicContestDto>> GetContest(int id, CancellationToken ct = default)
        => Ok(await contestService.GetContestByIdAsync(id, currentUser.Language, ct));

    [HttpPost("{id:int}/entries")]
    public async Task<ActionResult<ContestEntryPublicDto>> SubmitEntry(
        int id, [FromBody] SubmitContestEntryRequestDto request, CancellationToken ct = default)
    {
        var created = await contestService.SubmitEntryAsync(id, request, currentUser.Language, ct);
        return StatusCode(StatusCodes.Status201Created, created);
    }
}
