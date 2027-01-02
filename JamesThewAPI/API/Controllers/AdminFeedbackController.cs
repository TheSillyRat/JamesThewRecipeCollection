using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.DTOs.Feedback;
using JamesThewAPI.Bussiness.Interfaces;
using Microsoft.AspNetCore.Mvc;

namespace JamesThewAPI.API.Controllers;

[ApiController]
[Route("api/v1/admin/feedback")]
public class AdminFeedbackController(IFeedbackService feedbackService, ICurrentUserService currentUser) : ControllerBase
{
    [HttpGet]
    public async Task<ActionResult<PagedResultDto<FeedbackItemDto>>> GetAll(
        [FromQuery] string? targetType = "all",
        [FromQuery] int? recipeId = null,
        [FromQuery] int? rating = null,
        [FromQuery] string? replyStatus = "all",
        [FromQuery] string? q = null,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 15,
        CancellationToken ct = default)
        => Ok(await feedbackService.GetAdminFeedbackAsync(
            targetType, recipeId, rating, replyStatus, q, page, pageSize, currentUser.Language, ct));

    [HttpGet("summary")]
    public async Task<ActionResult<FeedbackSummaryDto>> GetSummary(
        [FromQuery] string? targetType = "all",
        [FromQuery] int? recipeId = null,
        CancellationToken ct = default)
        => Ok(await feedbackService.GetAdminFeedbackSummaryAsync(targetType, recipeId, ct));

    [HttpPatch("{id:int}/reply")]
    public async Task<ActionResult<FeedbackItemDto>> Reply(
        int id, [FromBody] ReplyFeedbackRequestDto request, CancellationToken ct = default)
        => Ok(await feedbackService.ReplyFeedbackAsync(id, request, currentUser.Language, ct));

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Delete(int id, CancellationToken ct = default)
    {
        await feedbackService.DeleteFeedbackAsync(id, ct);
        return NoContent();
    }
}
