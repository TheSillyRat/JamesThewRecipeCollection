using JamesThewAPI.Bussiness.DTOs.Auth;
using JamesThewAPI.Bussiness.Interfaces;
using Microsoft.AspNetCore.Mvc;

namespace JamesThewAPI.API.Controllers;

[ApiController]
[Route("api/v1/auth")]
public class AuthController(IAuthService authService) : ControllerBase
{
    [HttpPost("register")]
    public async Task<ActionResult<AuthResponseDto>> Register(
        [FromBody] RegisterRequestDto request, CancellationToken ct = default)
    {
        var result = await authService.RegisterAsync(request, ct);
        return StatusCode(StatusCodes.Status201Created, result);
    }

    [HttpPost("login")]
    public async Task<ActionResult<AuthResponseDto>> Login(
        [FromBody] LoginRequestDto request, CancellationToken ct = default)
        => Ok(await authService.LoginAsync(request, ct));

    [HttpPost("refresh")]
    public async Task<ActionResult<AuthResponseDto>> Refresh(
        [FromBody] RefreshTokenRequestDto request, CancellationToken ct = default)
        => Ok(await authService.RefreshAsync(request, ct));

    [HttpPost("logout")]
    public async Task<IActionResult> Logout(
        [FromBody] LogoutRequestDto request, CancellationToken ct = default)
    {
        await authService.LogoutAsync(request, ct);
        return NoContent();
    }

    [HttpGet("me")]
    public async Task<ActionResult<AuthUserDto>> Me(CancellationToken ct = default)
        => Ok(await authService.GetCurrentUserAsync(ct));
}
