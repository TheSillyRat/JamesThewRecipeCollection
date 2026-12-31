using JamesThewAPI.Bussiness.Common;

namespace JamesThewAPI.API.Middlewares;

public class LanguageMiddleware(RequestDelegate next)
{
    public Task InvokeAsync(HttpContext context)
    {
        var queryLang = context.Request.Query["lang"].FirstOrDefault();
        var headerLang = context.Request.Headers.AcceptLanguage.FirstOrDefault();
        context.Items["Lang"] = LanguageHelper.Normalize(
            !string.IsNullOrWhiteSpace(queryLang) ? queryLang : headerLang);

        return next(context);
    }
}
