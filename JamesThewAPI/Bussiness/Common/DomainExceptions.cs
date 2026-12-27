namespace JamesThewAPI.Bussiness.Common;

public class DomainException(string message, int statusCode = 400, string errorType = "domain-error")
    : Exception(message)
{
    public int StatusCode { get; } = statusCode;
    public string ErrorType { get; } = errorType;
}

public class NotFoundException(string message)
    : DomainException(message, 404, "not-found");

public class ForbiddenAccessException(string message)
    : DomainException(message, 403, "forbidden");

public class UnauthorizedAccessDomainException(string message = "Authentication is required.")
    : DomainException(message, 401, "unauthorized");

public class ConflictException(string message)
    : DomainException(message, 409, "conflict");
