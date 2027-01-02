using JamesThewAPI.Bussiness.Common;
using Xunit;

namespace JamesThewAPI.Tests;

public class SearchRelevanceScorerTests
{
    [Theory]
    [InlineData(null, "")]
    [InlineData("", "")]
    [InlineData("   \t  \n ", "")]
    [InlineData("  Phở   Bò  Tái  ", "pho bo tai")]
    [InlineData("Đậu Phụ Sốt Cà Chua", "dau phu sot ca chua")]
    [InlineData("đường   và   ĐÁ", "duong va da")]
    [InlineData("Crème Brûlée", "creme brulee")]
    public void Normalize_HandlesNullWhitespaceCaseAndVietnameseDiacritics(string? input, string expected)
    {
        Assert.Equal(expected, SearchRelevanceScorer.Normalize(input));
    }

    [Theory]
    [InlineData("risotto", "risotto", true)]
    [InlineData("risotto", "risoto", true)]   // deletion
    [InlineData("risoto", "risotto", true)]   // insertion
    [InlineData("risotto", "risotti", true)]  // substitution
    [InlineData("risotto", "risotx", false)]  // distance 2
    [InlineData("pasta", "pizza", false)]     // distance 3
    public void IsWithinEditDistanceOne_EvaluatesExactEditDistance(string a, string b, bool expected)
    {
        Assert.Equal(expected, SearchRelevanceScorer.IsWithinEditDistanceOne(a.AsSpan(), b.AsSpan()));
    }

    [Fact]
    public void ScoreTitle_AppliesStrictTierHierarchy()
    {
        var q = SearchRelevanceScorer.Normalize("Risotto");

        Assert.Equal(100, SearchRelevanceScorer.ScoreTitle(q, ["Risotto"]));
        Assert.Equal(70, SearchRelevanceScorer.ScoreTitle(q, ["Risotto Milanese"]));
        Assert.Equal(40, SearchRelevanceScorer.ScoreTitle(q, ["Truffle Risotto"]));
        Assert.Equal(20, SearchRelevanceScorer.ScoreTitle(SearchRelevanceScorer.Normalize("risoto"), ["Truffle Risotto"]));
        Assert.Equal(0, SearchRelevanceScorer.ScoreTitle(SearchRelevanceScorer.Normalize("pizza"), ["Truffle Risotto"]));
    }

    [Fact]
    public void ScoreTitle_DoesNotApplyFuzzyToShortTokens()
    {
        // "pho" length 3 < 4 -> must not match "pha"
        Assert.Equal(0, SearchRelevanceScorer.ScoreTitle(SearchRelevanceScorer.Normalize("pho"), ["Pha chế trà"]));
        // "cat" length 3 < 4 -> must not match "bat"
        Assert.Equal(0, SearchRelevanceScorer.ScoreTitle(SearchRelevanceScorer.Normalize("cat"), ["Bat Soup"]));
        // Exact contains still matches short token
        Assert.Equal(40, SearchRelevanceScorer.ScoreTitle(SearchRelevanceScorer.Normalize("pho"), ["Nước phở bò"]));
    }

    [Fact]
    public void ScoreTitle_TakesHighestSingleTierWithoutStackingTranslationsOrTokens()
    {
        var q = SearchRelevanceScorer.Normalize("dau phu");
        // EN contains, VI exact -> should return 100, not 140
        Assert.Equal(100, SearchRelevanceScorer.ScoreTitle(q, ["Crispy Dau Phu Bites", "Đậu phụ"]));

        // Two fuzzy tokens in the same title -> should return 20, not 40
        Assert.Equal(20, SearchRelevanceScorer.ScoreTitle(
            SearchRelevanceScorer.Normalize("trufle"),
            ["Truffle Truffle Oil Pasta"]));
    }

    [Fact]
    public void ScoreRecipe_CapsEachBonusOnceAndRanksByTotal()
    {
        var q = SearchRelevanceScorer.Normalize("garlic");

        // Exact title (100) + ingredient bonus once (20) + description bonus once (10) = 130
        var maxScore = SearchRelevanceScorer.ScoreRecipe(
            q,
            ["Garlic"],
            ["Fresh garlic oil", "Roasted garlic paste"],
            ["Garlic cloves", "Garlic powder"]);
        Assert.Equal(130, maxScore);

        // Contains title (40) + ingredient (20) + description (10) = 70 (same as prefix 70 with no bonus)
        var containsWithBonuses = SearchRelevanceScorer.ScoreRecipe(
            q,
            ["Roasted Garlic Pasta"],
            ["Infused with garlic."],
            ["Garlic", "Pasta"]);
        var prefixNoBonus = SearchRelevanceScorer.ScoreRecipe(
            q,
            ["Garlic Bread"],
            ["Crisp toasted slices."],
            ["Bread", "Butter"]);
        Assert.Equal(70, containsWithBonuses);
        Assert.Equal(70, prefixNoBonus);

        // Contains title (40) + ingredient (20) + description (10) = 70 beats fuzzy (20)
        // And prefix (70) + ingredient (20) = 90 beats exact (100)? No, 100 > 90;
        // whereas contains (40) + ingredient (20) + description (10) = 70 beats prefix (70) tie broken by date.
        var fuzzyWithBonuses = SearchRelevanceScorer.ScoreRecipe(
            SearchRelevanceScorer.Normalize("garlik"),
            ["Garlic Bread"],
            ["Strong garlik aroma."],
            ["Garlik"]);
        Assert.Equal(50, fuzzyWithBonuses); // 20 + 20 + 10
    }

    [Fact]
    public void ScoreTip_AppliesTitleAndSingleContentBonus()
    {
        var q = SearchRelevanceScorer.Normalize("muoi");

        Assert.Equal(0, SearchRelevanceScorer.ScoreTip(q, ["Cắt hành không cay"], ["Ngâm nước đá."]));
        Assert.Equal(10, SearchRelevanceScorer.ScoreTip(q, ["Cắt hành"], ["Rắc muối trước. Thêm muối sau."]));
        Assert.Equal(80, SearchRelevanceScorer.ScoreTip(q, ["Muối biển rang"], ["Cách rang muối ngon."]));
    }
}
