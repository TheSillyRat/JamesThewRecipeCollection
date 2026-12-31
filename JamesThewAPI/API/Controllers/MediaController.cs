using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.Interfaces;
using Microsoft.AspNetCore.Mvc;

namespace JamesThewAPI.API.Controllers;

[ApiController]
[Route("api/v1/media")]
public class MediaController(IFileStorageService fileStorage, ICurrentUserService currentUser) : ControllerBase
{
    [HttpPost("upload")]
    [RequestSizeLimit(6 * 1024 * 1024)]
    public async Task<ActionResult<object>> UploadImage(
        IFormFile file, [FromQuery] string folder = "tips", CancellationToken ct = default)
    {
        if (!currentUser.IsAuthenticated)
            throw new UnauthorizedAccessDomainException("Sign in to upload images.");

        var url = await fileStorage.SaveImageAsync(file, folder, ct);
        return Ok(new { url });
    }
}
