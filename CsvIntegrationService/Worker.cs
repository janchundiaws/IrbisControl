using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.Extensions.Options;

namespace CsvIntegrationService;

public sealed class Worker : BackgroundService
{
    private readonly ILogger<Worker> _logger;
    private readonly IOptionsMonitor<IntegracionOptions> _options;
    private readonly IHttpClientFactory _httpFactory;

    public Worker(ILogger<Worker> logger, IOptionsMonitor<IntegracionOptions> options, IHttpClientFactory httpFactory)
    {
        _logger = logger;
        _options = options;
        _httpFactory = httpFactory;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        while (!stoppingToken.IsCancellationRequested)
        {
            var options = _options.CurrentValue;
            try { await ProcessInputAsync(options, stoppingToken); }
            catch (Exception ex) { _logger.LogError(ex, "Error general durante el procesamiento"); }

            await Task.Delay(TimeSpan.FromMinutes(Math.Max(1, options.IntervaloMinutos)), stoppingToken);
        }
    }

    private async Task ProcessInputAsync(IntegracionOptions options, CancellationToken ct)
    {
        var configuredFile = !string.IsNullOrWhiteSpace(options.RutaArchivo)
            ? options.RutaArchivo.Trim()
            : options.RutaCsv?.Trim() ?? string.Empty;
        var inputDirectory = !string.IsNullOrWhiteSpace(configuredFile)
            ? Path.GetDirectoryName(configuredFile) ?? string.Empty
            : options.RutaEntrada?.Trim() ?? string.Empty;
        var outputDirectory = !string.IsNullOrWhiteSpace(options.RutaSalida)
            ? options.RutaSalida : Path.Combine(inputDirectory, "Salida");

        if (string.IsNullOrWhiteSpace(inputDirectory))
        {
            _logger.LogError("No se configuró RutaEntrada");
            return;
        }
        if (!Uri.TryCreate(options.ApiUrl, UriKind.Absolute, out var apiUri) || apiUri.Scheme != Uri.UriSchemeHttps)
        {
            _logger.LogError("ApiUrl debe contener una dirección HTTPS válida");
            return;
        }
        Directory.CreateDirectory(inputDirectory);
        Directory.CreateDirectory(outputDirectory);

        var files = !string.IsNullOrWhiteSpace(configuredFile)
            ? (File.Exists(configuredFile) ? new[] { configuredFile } : [])
            : Directory.EnumerateFiles(inputDirectory).Where(IsSupportedFile)
                .OrderBy(path => path, StringComparer.OrdinalIgnoreCase).ToArray();

        foreach (var file in files)
        {
            if (ct.IsCancellationRequested) break;
            await ProcessFileAsync(file, outputDirectory, apiUri, options, ct);
        }
    }

    private async Task ProcessFileAsync(string file, string outputDirectory,
        Uri apiUri, IntegracionOptions options, CancellationToken ct)
    {
        var fileName = Path.GetFileName(file);
        Exception? lastException = null;
        string? lastResponse = null;
        int? lastStatusCode = null;

        try
        {
            using (new FileStream(file, FileMode.Open, FileAccess.Read, FileShare.None)) { }
            var records = TabularFileReader.ReadRows(file).ToList();
            if (records.Count == 0)
                throw new InvalidDataException("El archivo no contiene filas de datos.");

            _logger.LogInformation("Enviando {Count} registros de {File} a {ApiUrl}", records.Count, fileName, apiUri);
            var client = _httpFactory.CreateClient();
            var token = NormalizeToken(options.Token);
            var maxAttempts = Math.Max(1, options.MaxRetries);
            var success = false;

            for (var attempt = 1; attempt <= maxAttempts && !ct.IsCancellationRequested; attempt++)
            {
                try
                {
                    using var request = new HttpRequestMessage(HttpMethod.Post, apiUri);
                    request.Headers.Accept.Add(new MediaTypeWithQualityHeaderValue("application/json"));
                    if (!string.IsNullOrWhiteSpace(token))
                        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token);
                    request.Content = JsonContent.Create(records);
                    using var requestCts = CancellationTokenSource.CreateLinkedTokenSource(ct);
                    requestCts.CancelAfter(TimeSpan.FromSeconds(Math.Max(1, options.RequestTimeoutSeconds)));
                    using var response = await client.SendAsync(request, requestCts.Token);
                    lastStatusCode = (int)response.StatusCode;
                    lastResponse = await response.Content.ReadAsStringAsync(ct);
                    if (response.IsSuccessStatusCode) { success = true; break; }

                    lastException = new HttpRequestException($"HTTP {(int)response.StatusCode} {response.ReasonPhrase}");
                    if ((int)response.StatusCode is >= 400 and < 500) break;
                }
                catch (Exception ex) when (ex is not OperationCanceledException || !ct.IsCancellationRequested)
                {
                    lastException = ex;
                    _logger.LogWarning(ex, "Intento {Attempt} fallido para {File}", attempt, fileName);
                }

                if (attempt < maxAttempts && !ct.IsCancellationRequested)
                {
                    var delaySeconds = Math.Max(1, options.RetryDelaySeconds) * Math.Pow(2, attempt - 1);
                    await Task.Delay(TimeSpan.FromSeconds(delaySeconds), ct);
                }
            }

            if (!success)
            {
                await WriteErrorAsync(outputDirectory, fileName, records.Count, lastStatusCode,
                    lastResponse, lastException, ct, apiUri, records);
                return;
            }

            await WriteSuccessAsync(outputDirectory, fileName, records.Count, lastStatusCode,
                lastResponse, records, ct);
            File.Delete(file);
            _logger.LogInformation("Archivo {File} enviado; resultado guardado en {OutputDirectory}", fileName, outputDirectory);
        }
        catch (IOException ex)
        {
            _logger.LogInformation(ex, "El archivo {File} todavía está en uso; se intentará nuevamente", fileName);
        }
        catch (Exception ex)
        {
            await WriteErrorAsync(outputDirectory, fileName, null, lastStatusCode, lastResponse, ex, ct);
        }
    }

    private static async Task WriteErrorAsync(string outputDirectory, string fileName, int? recordCount,
        int? statusCode, string? response, Exception? exception, CancellationToken ct,
        Uri? apiUri = null, IReadOnlyCollection<Dictionary<string, object?>>? records = null)
    {
        var errorId = DateTime.UtcNow.ToString("yyyyMMddHHmmssfff");
        var error = ClassifyError(statusCode, exception);
        var result = new
        {
            Status = "error",
            TimestampUtc = DateTime.UtcNow,
            File = fileName,
            Records = recordCount,
            HttpStatus = statusCode,
            ErrorType = error.Type,
            Message = error.Message,
            Response = response,
            Exception = exception?.ToString(),
            Endpoint = apiUri?.ToString(),
            Request = records
        };
        await WriteResultAsync(outputDirectory, fileName, errorId, "error", result, ct);
    }

    private static async Task WriteSuccessAsync(string outputDirectory, string fileName, int recordCount,
        int? statusCode, string? response, IReadOnlyCollection<Dictionary<string, object?>> records,
        CancellationToken ct)
    {
        var result = new
        {
            Status = "success",
            TimestampUtc = DateTime.UtcNow,
            File = fileName,
            Records = recordCount,
            HttpStatus = statusCode,
            Response = response,
            Request = records
        };
        await WriteResultAsync(outputDirectory, fileName, DateTime.UtcNow.ToString("yyyyMMddHHmmssfff"), "success", result, ct);
    }

    private static async Task WriteResultAsync(string outputDirectory, string fileName, string resultId,
        string resultType, object result, CancellationToken ct)
    {
        var path = Path.Combine(outputDirectory, $"{fileName}.{resultId}.{resultType}.json");
        var json = JsonSerializer.Serialize(result, new JsonSerializerOptions(JsonSerializerDefaults.Web)
        {
            WriteIndented = true
        });
        await File.WriteAllTextAsync(path, json, ct);
    }

    private static (string Type, string Message) ClassifyError(int? statusCode, Exception? exception)
    {
        return statusCode switch
        {
            401 or 403 => ("TokenInvalido",
                "El token fue rechazado. Verifique que sea vigente y esté configurado correctamente."),
            404 or 405 => ("EndpointIncorrecto",
                "El endpoint no existe o no acepta solicitudes POST. Verifique ApiUrl."),
            400 or 422 => ("ArchivoRechazado",
                "El API rechazó los datos del archivo. Revise Response para conocer los campos o valores inválidos."),
            >= 500 => ("ErrorServidorApi",
                "El API presentó un error temporal. El archivo permanecerá en Entrada para reintento."),
            _ when IsEndpointConnectionError(exception) => ("EndpointNoDisponible",
                "No fue posible conectar con el endpoint. Verifique ApiUrl, DNS y conexión a internet."),
            _ => ("ErrorDeEnvio",
                "No fue posible enviar el archivo. Revise Response y Exception para más detalle.")
        };
    }

    private static bool IsEndpointConnectionError(Exception? exception)
    {
        return exception is HttpRequestException or System.Net.Sockets.SocketException
            || exception?.InnerException is System.Net.Sockets.SocketException;
    }

    private static string NormalizeToken(string value)
    {
        const string prefix = "Bearer ";
        var trimmed = value.Trim();
        return trimmed.StartsWith(prefix, StringComparison.OrdinalIgnoreCase)
            ? trimmed[prefix.Length..].Trim() : trimmed;
    }

    private static bool IsSupportedFile(string path) =>
        Path.GetExtension(path).ToLowerInvariant() is ".csv" or ".tsv" or ".xlsx" or ".xlsm";
}
