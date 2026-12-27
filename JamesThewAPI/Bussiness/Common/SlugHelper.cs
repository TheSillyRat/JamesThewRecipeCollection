using System.Globalization;
using System.Text;
using System.Text.RegularExpressions;

namespace JamesThewAPI.Bussiness.Common;

public static partial class SlugHelper
{
    public static string Generate(string input)
    {
        if (string.IsNullOrWhiteSpace(input))
            return $"item-{Guid.NewGuid():N}"[..16];

        var normalized = input.Replace('đ', 'd').Replace('Đ', 'D').Normalize(NormalizationForm.FormD);
        var sb = new StringBuilder(normalized.Length);
        foreach (var c in normalized)
        {
            if (CharUnicodeInfo.GetUnicodeCategory(c) != UnicodeCategory.NonSpacingMark)
                sb.Append(c);
        }

        var ascii = sb.ToString().Normalize(NormalizationForm.FormC).ToLowerInvariant();
        ascii = NonAlphanumericRegex().Replace(ascii, "-");
        ascii = MultiDashRegex().Replace(ascii, "-").Trim('-');
        if (string.IsNullOrEmpty(ascii)) ascii = "entry";

        return ascii.Length > 140 ? ascii[..140].TrimEnd('-') : ascii;
    }

    [GeneratedRegex("[^a-z0-9]+")]
    private static partial Regex NonAlphanumericRegex();

    [GeneratedRegex("-{2,}")]
    private static partial Regex MultiDashRegex();
}
