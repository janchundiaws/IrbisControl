namespace CsvIntegrationService;

public class IntegracionOptions
{
    // Full path to the file that will be sent to the endpoint.
    public string RutaArchivo { get; set; } = string.Empty;
    // Full path to one CSV file. If omitted, RutaEntrada is used for backwards
    // compatibility and every CSV in that directory is processed.
    public string RutaCsv { get; set; } = string.Empty;
    public string RutaEntrada { get; set; } = string.Empty;
    public string RutaSalida { get; set; } = string.Empty;
    public string ApiUrl { get; set; } = string.Empty;
    public string Token { get; set; } = string.Empty;
    public int IntervaloMinutos { get; set; } = 5;
    // Retry and HTTP settings
    public int MaxRetries { get; set; } = 3;
    public int RetryDelaySeconds { get; set; } = 5;
    public int RequestTimeoutSeconds { get; set; } = 30;
}
