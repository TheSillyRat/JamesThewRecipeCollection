using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.DTOs.Catalog;
using JamesThewAPI.Bussiness.Interfaces;
using Microsoft.AspNetCore.Mvc;

namespace JamesThewAPI.API.Controllers;

[ApiController]
[Route("api/v1")]
public class CatalogController(ICatalogService catalogService, ICurrentUserService currentUser) : ControllerBase
{
    [HttpGet("categories")]
    public async Task<ActionResult<List<CategoryDto>>> GetCategories(CancellationToken ct)
        => Ok(await catalogService.GetCategoriesAsync(currentUser.Language, ct));

    [HttpGet("recipes")]
    public async Task<ActionResult<PagedResultDto<RecipeCatalogItemDto>>> GetRecipesCatalog(
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 6,
        [FromQuery] string? category = null,
        [FromQuery] string? access = null,
        [FromQuery] string? q = null,
        CancellationToken ct = default)
        => Ok(await catalogService.GetRecipesCatalogAsync(page, pageSize, category, access, q, currentUser.Language, ct));

    [HttpGet("recipes/{idOrSlug}")]
    public async Task<ActionResult<RecipeDetailPreviewDto>> GetRecipeDetail(
        string idOrSlug, CancellationToken ct = default)
        => Ok(await catalogService.GetRecipeDetailAsync(idOrSlug, currentUser.Language, ct));
}
