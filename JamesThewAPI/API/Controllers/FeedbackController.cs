using JamesThewAPI.Bussiness.DTOs.Feedback;
using JamesThewAPI.Bussiness.Interfaces;
using Microsoft.AspNetCore.Mvc;

namespace JamesThewAPI.API.Controllers;

[ApiController]
[Route("api/v1")]
public class FeedbackController(IFeedbackService feedbackService, ICurrentUserService currentUser) : ControllerBase
{
    [HttpGet("recipes/{recipeId:int}/feedback")]
    public async Task<ActionResult<RecipeFeedbackPageDto>> GetRecipeFeedback(
        int recipeId,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 10,
        CancellationToken ct = default)
        => Ok(await feedbackService.GetRecipeFeedbackAsync(recipeId, page, pageSize, currentUser.Language, ct));

    [HttpPost("feedback")]
    public async Task<ActionResult<FeedbackItemDto>> CreateFeedback(
        [FromBody] CreateFeedbackRequestDto request,
        CancellationToken ct = default)
    {
        var created = await feedbackService.CreateFeedbackAsync(request, currentUser.Language, ct);
        return StatusCode(StatusCodes.Status201Created, created);
    }
}
