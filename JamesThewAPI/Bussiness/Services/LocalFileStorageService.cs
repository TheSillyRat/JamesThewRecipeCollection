using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.Interfaces;

namespace JamesThewAPI.Bussiness.Services;

public class LocalFileStorageService(IWebHostEnvironment env) : IFileStorageService
{
    private const long MaxFileSizeBytes = 5 * 1024 * 1024;
    private static readonly HashSet<string> AllowedFolders = new(StringComparer.OrdinalIgnoreCase)
    {
        "tips", "avatars", "contests", "recipes"
    };

    public async Task<string> SaveImageAsync(IFormFile file, string folder, CancellationToken ct = default)
    {
        if (file == null || file.Length == 0)
            throw new DomainException("Image file is empty.");

        if (file.Length > MaxFileSizeBytes)
            throw new DomainException("Image file exceeds the maximum allowed size of 5 MB.");

        var safeFolder = AllowedFolders.Contains(folder) ? folder.ToLowerInvariant() : "tips";

        await using var stream = file.OpenReadStream();
        var header = new byte[12];
        var read = await stream.ReadAsync(header.AsMemory(0, header.Length), ct);
        var ext = DetectImageExtension(header, read)
            ?? throw new DomainException("Unsupported image format. Only JPG, PNG, and WEBP images are allowed.");

        var webRoot = string.IsNullOrWhiteSpace(env.WebRootPath)
            ? Path.Combine(env.ContentRootPath, "wwwroot")
            : env.WebRootPath;

        var targetDir = Path.Combine(webRoot, "uploads", safeFolder);
        Directory.CreateDirectory(targetDir);

        var fileName = $"{Guid.NewGuid():N}{ext}";
        stream.Position = 0;
        await using var output = new FileStream(Path.Combine(targetDir, fileName), FileMode.Create, FileAccess.Write, FileShare.None);
        await stream.CopyToAsync(output, ct);

        return $"/uploads/{safeFolder}/{fileName}";
    }

    private static string? DetectImageExtension(byte[] b, int len)
    {
        if (len >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF)
            return ".jpg";

        if (len >= 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47 &&
            b[4] == 0x0D && b[5] == 0x0A && b[6] == 0x1A && b[7] == 0x0A)
            return ".png";

        if (len >= 12 && b[0] == 0x52 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x46 &&
            b[8] == 0x57 && b[9] == 0x45 && b[10] == 0x42 && b[11] == 0x50)
            return ".webp";

        return null;
    }
}
