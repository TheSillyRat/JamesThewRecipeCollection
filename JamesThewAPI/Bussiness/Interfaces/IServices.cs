using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.DTOs.Announcements;
using JamesThewAPI.Bussiness.DTOs.Auth;
using JamesThewAPI.Bussiness.DTOs.Catalog;
using JamesThewAPI.Bussiness.DTOs.Contests;
using JamesThewAPI.Bussiness.DTOs.Feedback;
using JamesThewAPI.Bussiness.DTOs.Profile;
using JamesThewAPI.Bussiness.DTOs.Tips;

namespace JamesThewAPI.Bussiness.Interfaces;

public interface ICurrentUserService
{
    int? UserId { get; }
    string Role { get; }
    string Language { get; }
    bool IsAuthenticated { get; }
    bool IsAdmin { get; }
    Task<bool> HasActivePremiumAccessAsync(CancellationToken ct = default);
}

public interface ICatalogService
{
    Task<List<CategoryDto>> GetCategoriesAsync(string lang, CancellationToken ct = default);
    Task<PagedResultDto<RecipeCatalogItemDto>> GetRecipesCatalogAsync(
        int page, int pageSize, string? categorySlug, string? accessFilter,
        string? searchQuery, string lang, CancellationToken ct = default);
    Task<RecipeDetailPreviewDto> GetRecipeDetailAsync(string idOrSlug, string lang, CancellationToken ct = default);
}

public interface ITipService
{
    Task<PagedResultDto<TipDto>> GetTipsAsync(
        int page, int pageSize, string? scope, string? searchQuery, string lang, CancellationToken ct = default);
    Task<TipDto> GetTipByIdOrSlugAsync(string idOrSlug, string lang, CancellationToken ct = default);
    Task<TipDto> CreateTipAsync(UpsertTipRequestDto request, string lang, CancellationToken ct = default);
    Task<TipDto> UpdateTipAsync(int id, UpsertTipRequestDto request, string lang, CancellationToken ct = default);
    Task DeleteTipAsync(int id, CancellationToken ct = default);
}

public interface IContestAdminService
{
    Task<List<ContestAdminDto>> GetContestsAsync(string? statusFilter, string lang, CancellationToken ct = default);
    Task<ContestAdminDto> GetContestByIdAsync(int id, string lang, CancellationToken ct = default);
    Task<ContestAdminDto> CreateContestAsync(UpsertContestRequestDto request, string lang, CancellationToken ct = default);
    Task<ContestAdminDto> UpdateContestAsync(int id, UpsertContestRequestDto request, string lang, CancellationToken ct = default);
    Task<ContestAdminDto> UpdateContestStatusAsync(int id, UpdateContestStatusRequestDto request, string lang, CancellationToken ct = default);
    Task DeleteContestAsync(int id, CancellationToken ct = default);
    Task<List<ContestEntryReviewDto>> GetContestEntriesAsync(int contestId, CancellationToken ct = default);
    Task<ContestEntryReviewDto> JudgeEntryAsync(int contestId, int entryId, JudgeContestEntryRequestDto request, CancellationToken ct = default);
    Task<AnnouncementDto> AnnounceWinnerAsync(int contestId, AnnounceWinnerRequestDto request, string lang, CancellationToken ct = default);
}

public interface IAnnouncementService
{
    Task<PagedResultDto<AnnouncementDto>> GetAnnouncementsAsync(int page, int pageSize, string lang, CancellationToken ct = default);
}

public interface IProfileService
{
    Task<UserProfileDto> GetMyProfileAsync(string lang, CancellationToken ct = default);
    Task<UserProfileDto> UpdateMyProfileAsync(UpdateProfileRequestDto request, string lang, CancellationToken ct = default);
}

public interface IFileStorageService
{
    Task<string> SaveImageAsync(IFormFile file, string folder, CancellationToken ct = default);
}

public interface IAuthService
{
    Task<AuthResponseDto> RegisterAsync(RegisterRequestDto request, CancellationToken ct = default);
    Task<AuthResponseDto> LoginAsync(LoginRequestDto request, CancellationToken ct = default);
    Task<AuthResponseDto> RefreshAsync(RefreshTokenRequestDto request, CancellationToken ct = default);
    Task LogoutAsync(LogoutRequestDto request, CancellationToken ct = default);
    Task<AuthUserDto> GetCurrentUserAsync(CancellationToken ct = default);
}

public interface IContestUserService
{
    Task<List<PublicContestDto>> GetContestsAsync(string? statusFilter, string lang, CancellationToken ct = default);
    Task<PublicContestDto> GetContestByIdAsync(int id, string lang, CancellationToken ct = default);
    Task<ContestEntryPublicDto> SubmitEntryAsync(int contestId, SubmitContestEntryRequestDto request, string lang, CancellationToken ct = default);
    Task<List<ContestEntryPublicDto>> GetMyEntriesAsync(string lang, CancellationToken ct = default);
}

public interface IFeedbackService
{
    Task<RecipeFeedbackPageDto> GetRecipeFeedbackAsync(int recipeId, int page, int pageSize, string lang, CancellationToken ct = default);
    Task<FeedbackItemDto> CreateFeedbackAsync(CreateFeedbackRequestDto request, string lang, CancellationToken ct = default);
    Task<PagedResultDto<FeedbackItemDto>> GetAdminFeedbackAsync(
        string? targetType, int? recipeId, int? rating, string? replyStatus, string? searchQuery,
        int page, int pageSize, string lang, CancellationToken ct = default);
    Task<FeedbackSummaryDto> GetAdminFeedbackSummaryAsync(string? targetType, int? recipeId, CancellationToken ct = default);
    Task<FeedbackItemDto> ReplyFeedbackAsync(int id, ReplyFeedbackRequestDto request, string lang, CancellationToken ct = default);
    Task DeleteFeedbackAsync(int id, CancellationToken ct = default);
}
