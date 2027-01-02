using System.Globalization;
using System.Text;

namespace JamesThewAPI.Bussiness.Common;

public static class SearchRelevanceScorer
{
    public const int ExactTitleScore = 100;
    public const int PrefixTitleScore = 70;
    public const int ContainsTitleScore = 40;
    public const int FuzzyTitleScore = 20;
    public const int IngredientBonusScore = 20;
    public const int DescriptionOrContentBonusScore = 10;
    public const int MinFuzzyTokenLength = 4;
    public const int TipSummaryMaxLength = 150;

    public static string Normalize(string? input)
    {
        if (string.IsNullOrWhiteSpace(input))
            return string.Empty;

        var decomposed = input.Trim().Normalize(NormalizationForm.FormD);
        var sb = new StringBuilder(decomposed.Length);
        var pendingSpace = false;

        foreach (var rawChar in decomposed)
        {
            if (CharUnicodeInfo.GetUnicodeCategory(rawChar) == UnicodeCategory.NonSpacingMark)
                continue;

            if (char.IsWhiteSpace(rawChar))
            {
                if (sb.Length > 0)
                    pendingSpace = true;
                continue;
            }

            if (pendingSpace)
            {
                sb.Append(' ');
                pendingSpace = false;
            }

            var ch = rawChar switch
            {
                'đ' or 'Đ' => 'd',
                _ => char.ToLowerInvariant(rawChar)
            };

            sb.Append(ch);
        }

        return sb.ToString();
    }

    public static string[] Tokenize(string normalized)
    {
        if (string.IsNullOrEmpty(normalized))
            return [];

        var tokens = new List<string>();
        var start = -1;

        for (var i = 0; i < normalized.Length; i++)
        {
            if (char.IsLetterOrDigit(normalized[i]))
            {
                if (start < 0)
                    start = i;
            }
            else if (start >= 0)
            {
                tokens.Add(normalized[start..i]);
                start = -1;
            }
        }

        if (start >= 0)
            tokens.Add(normalized[start..]);

        return [.. tokens];
    }

    public static bool IsWithinEditDistanceOne(ReadOnlySpan<char> a, ReadOnlySpan<char> b)
    {
        var lenDiff = Math.Abs(a.Length - b.Length);
        if (lenDiff > 1)
            return false;

        if (a.Length == b.Length)
        {
            var diffs = 0;
            for (var i = 0; i < a.Length; i++)
            {
                if (a[i] != b[i] && ++diffs > 1)
                    return false;
            }
            return true;
        }

        var shorter = a.Length < b.Length ? a : b;
        var longer = a.Length < b.Length ? b : a;
        var iShort = 0;
        var iLong = 0;
        var skipped = false;

        while (iShort < shorter.Length && iLong < longer.Length)
        {
            if (shorter[iShort] == longer[iLong])
            {
                iShort++;
                iLong++;
                continue;
            }

            if (skipped)
                return false;

            skipped = true;
            iLong++;
        }

        return true;
    }

    public static int ScoreTitle(string normalizedQuery, IEnumerable<string?> rawTitles)
    {
        if (string.IsNullOrEmpty(normalizedQuery))
            return 0;

        var queryTokens = Tokenize(normalizedQuery);
        var fuzzyQueryTokens = queryTokens.Where(t => t.Length >= MinFuzzyTokenLength).ToArray();
        var best = 0;

        foreach (var rawTitle in rawTitles)
        {
            if (string.IsNullOrWhiteSpace(rawTitle))
                continue;

            var normTitle = Normalize(rawTitle);
            if (string.IsNullOrEmpty(normTitle))
                continue;

            int tier;
            if (normTitle == normalizedQuery)
            {
                tier = ExactTitleScore;
            }
            else if (normTitle.StartsWith(normalizedQuery, StringComparison.Ordinal))
            {
                tier = PrefixTitleScore;
            }
            else if (normTitle.Contains(normalizedQuery, StringComparison.Ordinal))
            {
                tier = ContainsTitleScore;
            }
            else if (fuzzyQueryTokens.Length > 0 && HasFuzzyTokenMatch(fuzzyQueryTokens, normTitle))
            {
                tier = FuzzyTitleScore;
            }
            else
            {
                tier = 0;
            }

            if (tier > best)
                best = tier;

            if (best == ExactTitleScore)
                return ExactTitleScore;
        }

        return best;
    }

    public static int ScoreRecipe(
        string normalizedQuery,
        IEnumerable<string?> titles,
        IEnumerable<string?> descriptions,
        IEnumerable<string?> visibleIngredients)
    {
        if (string.IsNullOrEmpty(normalizedQuery))
            return 0;

        var titleScore = ScoreTitle(normalizedQuery, titles);
        var ingredientBonus = visibleIngredients.Any(i =>
            !string.IsNullOrWhiteSpace(i) &&
            Normalize(i).Contains(normalizedQuery, StringComparison.Ordinal))
            ? IngredientBonusScore
            : 0;
        var descriptionBonus = descriptions.Any(d =>
            !string.IsNullOrWhiteSpace(d) &&
            Normalize(d).Contains(normalizedQuery, StringComparison.Ordinal))
            ? DescriptionOrContentBonusScore
            : 0;

        return titleScore + ingredientBonus + descriptionBonus;
    }

    public static int ScoreTip(
        string normalizedQuery,
        IEnumerable<string?> titles,
        IEnumerable<string?> visibleContents)
    {
        if (string.IsNullOrEmpty(normalizedQuery))
            return 0;

        var titleScore = ScoreTitle(normalizedQuery, titles);
        var contentBonus = visibleContents.Any(c =>
            !string.IsNullOrWhiteSpace(c) &&
            Normalize(c).Contains(normalizedQuery, StringComparison.Ordinal))
            ? DescriptionOrContentBonusScore
            : 0;

        return titleScore + contentBonus;
    }

    public static string MakeTipSummaryPreview(string? fullContent)
    {
        var content = fullContent ?? string.Empty;
        return content.Length > TipSummaryMaxLength
            ? content[..(TipSummaryMaxLength - 3)].TrimEnd() + "..."
            : content;
    }

    private static bool HasFuzzyTokenMatch(string[] fuzzyQueryTokens, string normalizedTitle)
    {
        var titleTokens = Tokenize(normalizedTitle);
        if (titleTokens.Length == 0)
            return false;

        foreach (var qt in fuzzyQueryTokens)
        {
            foreach (var tt in titleTokens)
            {
                if (IsWithinEditDistanceOne(qt.AsSpan(), tt.AsSpan()))
                    return true;
            }
        }

        return false;
    }
}
