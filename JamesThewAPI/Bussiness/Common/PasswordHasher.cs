using System.Security.Cryptography;
using System.Text;

namespace JamesThewAPI.Bussiness.Common;

public static class PasswordHasher
{
    private const string Prefix = "pbkdf2_sha256";
    private const int DefaultIterations = 100_000;
    private const int SaltSize = 16;
    private const int KeySize = 32;

    public static string Hash(string password)
    {
        var salt = RandomNumberGenerator.GetBytes(SaltSize);
        var derived = Rfc2898DeriveBytes.Pbkdf2(
            Encoding.UTF8.GetBytes(password),
            salt,
            DefaultIterations,
            HashAlgorithmName.SHA256,
            KeySize);

        return $"{Prefix}${DefaultIterations}${Convert.ToBase64String(salt)}${Convert.ToBase64String(derived)}";
    }

    public static string HashLegacySha256(string password)
    {
        var bytes = SHA256.HashData(Encoding.UTF8.GetBytes(password));
        return Convert.ToHexString(bytes).ToLowerInvariant();
    }

    public static bool Verify(string password, string storedHash, out bool needsRehash)
    {
        needsRehash = false;
        if (string.IsNullOrWhiteSpace(password) || string.IsNullOrWhiteSpace(storedHash))
            return false;

        if (storedHash.StartsWith($"{Prefix}$", StringComparison.Ordinal))
        {
            var parts = storedHash.Split('$');
            if (parts.Length != 4 || !int.TryParse(parts[1], out var iterations) || iterations < 10_000)
                return false;

            byte[] salt;
            byte[] expected;
            try
            {
                salt = Convert.FromBase64String(parts[2]);
                expected = Convert.FromBase64String(parts[3]);
            }
            catch (FormatException)
            {
                return false;
            }

            var actual = Rfc2898DeriveBytes.Pbkdf2(
                Encoding.UTF8.GetBytes(password),
                salt,
                iterations,
                HashAlgorithmName.SHA256,
                expected.Length);

            return CryptographicOperations.FixedTimeEquals(actual, expected);
        }

        // Legacy plain lowercase-hex SHA-256 (used by seeded accounts in DbSeeder.cs)
        var legacyComputed = Encoding.UTF8.GetBytes(HashLegacySha256(password));
        var legacyStored = Encoding.UTF8.GetBytes(storedHash.Trim().ToLowerInvariant());
        if (legacyComputed.Length != legacyStored.Length)
            return false;

        var matched = CryptographicOperations.FixedTimeEquals(legacyComputed, legacyStored);
        needsRehash = matched;
        return matched;
    }
}
