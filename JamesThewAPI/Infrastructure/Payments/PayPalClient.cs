using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using JamesThewAPI.Bussiness.Common;
using JamesThewAPI.Bussiness.Interfaces;
using Microsoft.Extensions.Options;

namespace JamesThewAPI.Infrastructure.Payments;

public class PayPalClient(HttpClient httpClient, IOptions<PayPalSettings> options) : IPayPalClient
{
    private readonly PayPalSettings _settings = options.Value;
    private string? _accessToken;
    private DateTime _tokenExpiry;

    public async Task<string> GetAccessTokenAsync(CancellationToken ct = default)
    {
        if (_accessToken != null && DateTime.UtcNow < _tokenExpiry.AddMinutes(-5))
        {
            return _accessToken;
        }

        if (string.IsNullOrEmpty(_settings.ClientId) || string.IsNullOrEmpty(_settings.ClientSecret))
        {
            throw new DomainException("PayPal credentials are not configured.", 500);
        }

        var authHeader = Convert.ToBase64String(Encoding.UTF8.GetBytes($"{_settings.ClientId}:{_settings.ClientSecret}"));
        var request = new HttpRequestMessage(HttpMethod.Post, $"{_settings.BaseUrl}/v1/oauth2/token")
        {
            Content = new FormUrlEncodedContent(new Dictionary<string, string>
            {
                { "grant_type", "client_credentials" }
            })
        };
        request.Headers.Authorization = new AuthenticationHeaderValue("Basic", authHeader);

        var response = await httpClient.SendAsync(request, ct);
        if (!response.IsSuccessStatusCode)
        {
            var err = await response.Content.ReadAsStringAsync(ct);
            throw new DomainException($"Failed to get PayPal access token: {err}", 500);
        }

        var content = await response.Content.ReadAsStringAsync(ct);
        using var doc = JsonDocument.Parse(content);
        _accessToken = doc.RootElement.GetProperty("access_token").GetString()!;
        var expiresIn = doc.RootElement.GetProperty("expires_in").GetInt32();
        _tokenExpiry = DateTime.UtcNow.AddSeconds(expiresIn);

        return _accessToken;
    }

    public async Task<(string OrderId, string ApprovalUrl)> CreateOrderAsync(decimal amountUsd, string planName, string planCode, CancellationToken ct = default)
    {
        var token = await GetAccessTokenAsync(ct);

        var payload = new
        {
            intent = "CAPTURE",
            purchase_units = new[]
            {
                new
                {
                    reference_id = planCode,
                    description = planName,
                    amount = new
                    {
                        currency_code = "USD",
                        value = amountUsd.ToString("F2")
                    }
                }
            },
            payment_source = new
            {
                paypal = new
                {
                    experience_context = new
                    {
                        payment_method_preference = "IMMEDIATE_PAYMENT_REQUIRED",
                        brand_name = "JamesThew",
                        locale = "en-US",
                        landing_page = "LOGIN",
                        user_action = "PAY_NOW",
                        return_url = _settings.ReturnUrl,
                        cancel_url = _settings.CancelUrl
                    }
                }
            }
        };

        var request = new HttpRequestMessage(HttpMethod.Post, $"{_settings.BaseUrl}/v2/checkout/orders")
        {
            Content = new StringContent(JsonSerializer.Serialize(payload), Encoding.UTF8, "application/json")
        };
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token);

        var response = await httpClient.SendAsync(request, ct);
        if (!response.IsSuccessStatusCode)
        {
            var err = await response.Content.ReadAsStringAsync(ct);
            throw new DomainException($"Failed to create PayPal order: {err}", 500);
        }

        var content = await response.Content.ReadAsStringAsync(ct);
        using var doc = JsonDocument.Parse(content);
        var orderId = doc.RootElement.GetProperty("id").GetString()!;

        string approvalUrl = string.Empty;
        var links = doc.RootElement.GetProperty("links").EnumerateArray();
        foreach (var link in links)
        {
            if (link.GetProperty("rel").GetString() == "payer-action")
            {
                approvalUrl = link.GetProperty("href").GetString()!;
                break;
            }
        }

        return (orderId, approvalUrl);
    }

    public async Task<(bool IsCompleted, string? CaptureId, string? PayerEmail)> CaptureOrderAsync(string orderId, CancellationToken ct = default)
    {
        var token = await GetAccessTokenAsync(ct);

        var request = new HttpRequestMessage(HttpMethod.Post, $"{_settings.BaseUrl}/v2/checkout/orders/{orderId}/capture");
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token);
        request.Content = new StringContent("", Encoding.UTF8, "application/json"); // Required by some HTTP clients for POST

        var response = await httpClient.SendAsync(request, ct);
        if (!response.IsSuccessStatusCode)
        {
            var err = await response.Content.ReadAsStringAsync(ct);
            // Non-200 could mean it failed to capture (e.g. insufficient funds)
            return (false, null, null);
        }

        var content = await response.Content.ReadAsStringAsync(ct);
        using var doc = JsonDocument.Parse(content);

        var status = doc.RootElement.GetProperty("status").GetString();
        if (status != "COMPLETED")
        {
            return (false, null, null);
        }

        var purchaseUnits = doc.RootElement.GetProperty("purchase_units");
        var captureId = purchaseUnits[0].GetProperty("payments").GetProperty("captures")[0].GetProperty("id").GetString();

        string? payerEmail = null;
        if (doc.RootElement.TryGetProperty("payer", out var payerInfo) && payerInfo.TryGetProperty("email_address", out var emailProp))
        {
            payerEmail = emailProp.GetString();
        }

        return (true, captureId, payerEmail);
    }
}
