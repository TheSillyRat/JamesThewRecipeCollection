namespace JamesThewAPI.Bussiness.Common;

public static class ContestStateMachine
{
    public const string Upcoming = "Upcoming";
    public const string Open = "Open";
    public const string Reviewing = "Reviewing";
    public const string Announced = "Announced";
    public const string Cancelled = "Cancelled";

    public static readonly IReadOnlySet<string> ValidStatuses =
        new HashSet<string>(StringComparer.OrdinalIgnoreCase)
        {
            Upcoming, Open, Reviewing, Announced, Cancelled
        };

    private static readonly Dictionary<string, string[]> AllowedTransitions = new(StringComparer.OrdinalIgnoreCase)
    {
        [Upcoming] = [Open, Cancelled],
        [Open] = [Reviewing, Cancelled],
        [Reviewing] = [Open, Cancelled],
        [Cancelled] = [Upcoming],
        [Announced] = []
    };

    public static string Normalize(string status) => status.Trim().ToLowerInvariant() switch
    {
        "upcoming" => Upcoming,
        "open" => Open,
        "reviewing" => Reviewing,
        "announced" => Announced,
        "cancelled" => Cancelled,
        _ => throw new DomainException($"Invalid contest status '{status}'. Allowed: Upcoming, Open, Reviewing, Announced, Cancelled.")
    };

    public static List<string> GetAllowedNextStatuses(string currentStatus, DateTime submissionEndAtUtc, DateTime nowUtc)
    {
        if (!AllowedTransitions.TryGetValue(currentStatus, out var targets))
            return [];

        return targets
            .Where(t => !t.Equals(Open, StringComparison.OrdinalIgnoreCase) || submissionEndAtUtc > nowUtc)
            .ToList();
    }

    public static void ValidateTransition(
        string currentStatus, string targetStatus,
        DateTime submissionStartAtUtc, DateTime submissionEndAtUtc, DateTime nowUtc)
    {
        var current = Normalize(currentStatus);
        var target = Normalize(targetStatus);
        if (current == target) return;

        if (target == Announced)
            throw new DomainException("A contest can only move to 'Announced' by selecting a winner and publishing an official announcement.");

        if (!AllowedTransitions.TryGetValue(current, out var allowed) || !allowed.Contains(target))
            throw new DomainException($"Invalid contest state transition from '{current}' to '{target}'.");

        if (target == Open && submissionEndAtUtc <= nowUtc)
            throw new DomainException("Cannot open contest because the submission deadline has already passed. Extend the deadline first.");

        if (submissionEndAtUtc <= submissionStartAtUtc)
            throw new DomainException("Submission end date must be strictly after the start date.");
    }

    public static void ValidateDeadlines(DateTime startAtUtc, DateTime endAtUtc, string status, DateTime nowUtc, bool isCreate)
    {
        if (endAtUtc <= startAtUtc)
            throw new DomainException("Submission deadline (End Date) must be strictly after Submission Start Date.");

        if ((endAtUtc - startAtUtc).TotalHours < 1)
            throw new DomainException("Contest submission window must be at least 1 hour long.");

        if (status == Open && endAtUtc <= nowUtc)
            throw new DomainException("An Open contest must have a submission deadline in the future.");

        if (isCreate && status == Upcoming && endAtUtc <= nowUtc)
            throw new DomainException("A new Upcoming contest must have a future submission deadline.");
    }
}
