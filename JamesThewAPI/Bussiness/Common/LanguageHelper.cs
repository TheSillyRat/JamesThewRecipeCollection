namespace JamesThewAPI.Bussiness.Common;

public static class LanguageHelper
{
    public static string Normalize(string? lang)
    {
        if (string.IsNullOrWhiteSpace(lang)) return "en";
        var primary = lang.Split(',')[0].Trim().ToLowerInvariant();
        return primary.StartsWith("vi") ? "vi" : "en";
    }

    public static (T? Translation, string ResolvedLang, bool IsFallback) Resolve<T>(
        IEnumerable<T> translations, Func<T, string> langSelector, string preferredLang) where T : class
    {
        var normalized = Normalize(preferredLang);
        var list = translations.ToList();
        if (list.Count == 0) return (null, normalized, false);

        var exact = list.FirstOrDefault(t => langSelector(t).Equals(normalized, StringComparison.OrdinalIgnoreCase));
        if (exact != null) return (exact, normalized, false);

        var fallback = list.FirstOrDefault(t => langSelector(t).Equals("en", StringComparison.OrdinalIgnoreCase)) ?? list[0];
        var resolvedCode = Normalize(langSelector(fallback));
        return (fallback, resolvedCode, !resolvedCode.Equals(normalized, StringComparison.OrdinalIgnoreCase));
    }
}
