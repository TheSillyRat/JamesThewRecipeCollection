using JamesThewAPI.Bussiness.DTOs.Profile;
using JamesThewAPI.Bussiness.Interfaces;
using Microsoft.AspNetCore.Mvc;

namespace JamesThewAPI.API.Controllers;

[ApiController]
[Route("api/v1/profile")]
public class ProfileController(IProfileService profileService, ICurrentUserService currentUser) : ControllerBase
{
    [HttpGet]
    public async Task<ActionResult<UserProfileDto>> GetMyProfile(CancellationToken ct = default)
        => Ok(await profileService.GetMyProfileAsync(currentUser.Language, ct));

    [HttpPut]
    public async Task<ActionResult<UserProfileDto>> UpdateMyProfile(
        [FromBody] UpdateProfileRequestDto request, CancellationToken ct = default)
        => Ok(await profileService.UpdateMyProfileAsync(request, currentUser.Language, ct));
}
