using System.Text.Json;
using JamesThewAPI.Bussiness.Common;

namespace JamesThewAPI.API.Middlewares;

public class GlobalExceptionMiddleware(RequestDelegate next, ILogger<GlobalExceptionMiddleware> logger)
{
    public async Task InvokeAsync(HttpContext context)
    {
        try
        {
            await next(context);
        }
        catch (DomainException ex)
        {
            await WriteErrorAsync(context, ex.StatusCode, ex.ErrorType, ex.Message);
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Unhandled exception on {Method} {Path}", context.Request.Method, context.Request.Path);
            await WriteErrorAsync(context, 500, "internal-server-error", "An unexpected server error occurred.");
        }
    }

    private static Task WriteErrorAsync(HttpContext context, int statusCode, string type, string message)
    {
        context.Response.StatusCode = statusCode;
        context.Response.ContentType = "application/problem+json";

        var payload = new
        {
            type = $"https://jamesthew.com/errors/{type}",
            title = type,
            status = statusCode,
            detail = message,
            message
        };

        return context.Response.WriteAsync(JsonSerializer.Serialize(payload));
    }
}
