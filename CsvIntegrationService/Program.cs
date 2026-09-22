using CsvIntegrationService;
using Microsoft.Extensions.Hosting.WindowsServices;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Security.Principal;
using System.ServiceProcess;
using System.Text.Json;
using Microsoft.Win32;
using System.Windows.Forms;

// Support one-time install/uninstall from the published executable:
// - run exe --install [--serviceName Name]
// - run exe --uninstall [--serviceName Name]
// The commands must be run as Administrator.

string serviceName = "CsvIntegrationService";
bool doInstall = false;
bool doUninstall = false;
bool isWindowsService = WindowsServiceHelpers.IsWindowsService();
bool useInstallationWizard = false;

for (int i = 0; i < args.Length; i++)
{
    var a = args[i];
    if (string.Equals(a, "--install", StringComparison.OrdinalIgnoreCase)) doInstall = true;
    if (string.Equals(a, "--uninstall", StringComparison.OrdinalIgnoreCase)) doUninstall = true;
    if ((string.Equals(a, "--serviceName", StringComparison.OrdinalIgnoreCase) || string.Equals(a, "--service-name", StringComparison.OrdinalIgnoreCase)) && i + 1 < args.Length)
    {
        serviceName = args[i + 1];
        i++;
    }
}

bool ServiceExists() => ServiceController.GetServices()
    .Any(service => string.Equals(service.ServiceName, serviceName, StringComparison.OrdinalIgnoreCase));

// When a user opens the published executable, use it as a one-click
// installer/uninstaller. When SCM launches it, continue as a normal service.
if (!isWindowsService && !doInstall && !doUninstall)
{
    if (ServiceExists())
    {
        var confirmation = NativeDialog.Confirm(
            "El servicio ya está instalado.\n\n" +
            "¿Desea desinstalarlo y eliminar los archivos de la aplicación?",
            "Integración CSV");

        if (!confirmation)
            return;

        doUninstall = true;
    }
    else
    {
        doInstall = true;
        useInstallationWizard = true;
    }
}

bool IsAdministrator()
{
    try
    {
        using var identity = WindowsIdentity.GetCurrent();
        var principal = new WindowsPrincipal(identity);
        return principal.IsInRole(WindowsBuiltInRole.Administrator);
    }
    catch
    {
        return false;
    }
}

int RunSc(string arguments)
{
    var scPath = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Windows), "System32", "sc.exe");
    var psi = new ProcessStartInfo(scPath, arguments)
    {
        RedirectStandardOutput = true,
        RedirectStandardError = true,
        UseShellExecute = false,
        CreateNoWindow = true
    };
    using var p = Process.Start(psi)!;
    var outText = p.StandardOutput.ReadToEnd();
    var errText = p.StandardError.ReadToEnd();
    p.WaitForExit();
    Console.WriteLine(outText);
    if (!string.IsNullOrWhiteSpace(errText)) Console.Error.WriteLine(errText);
    return p.ExitCode;
}

int RunIcacls(string directory)
{
    var icaclsPath = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.System),
        "icacls.exe");
    var psi = new ProcessStartInfo(
        icaclsPath,
        $"\"{directory}\" /grant *S-1-5-32-545:(OI)(CI)M /T /C")
    {
        RedirectStandardOutput = true,
        RedirectStandardError = true,
        UseShellExecute = false,
        CreateNoWindow = true
    };
    using var process = Process.Start(psi)!;
    process.WaitForExit();
    return process.ExitCode;
}

string? SelectInstallationDirectory()
{
    string? selectedPath = null;
    var thread = new Thread(() =>
    {
        using var dialog = new FolderBrowserDialog
        {
            Description = "Seleccione la carpeta contenedora. El programa se instalará dentro de una subcarpeta llamada 'Integracion CSV'.",
            UseDescriptionForTitle = true,
            SelectedPath = Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles),
            ShowNewFolderButton = true
        };

        if (dialog.ShowDialog() == DialogResult.OK)
            selectedPath = dialog.SelectedPath;
    });
    thread.SetApartmentState(ApartmentState.STA);
    thread.Start();
    thread.Join();
    return selectedPath;
}

InstallationSettings? SelectApiSettings()
{
    InstallationSettings? settings = null;
    var thread = new Thread(() =>
    {
        using var dialog = new ApiSettingsDialog();
        if (dialog.ShowDialog() == DialogResult.OK)
            settings = new InstallationSettings(
                dialog.ApiUrl,
                dialog.UseToken ? dialog.Token : string.Empty,
                dialog.IntervaloMinutos,
                dialog.MaxRetries,
                dialog.RetryDelaySeconds,
                dialog.RequestTimeoutSeconds);
    });
    thread.SetApartmentState(ApartmentState.STA);
    thread.Start();
    thread.Join();
    return settings;
}

string PrepareInstallation(
    string sourceExecutable,
    string installationDirectory,
    InstallationSettings settings)
{
    var selectedDirectory = Path.GetFullPath(installationDirectory);
    var fullInstallationDirectory = string.Equals(
        Path.GetFileName(selectedDirectory.TrimEnd(Path.DirectorySeparatorChar)),
        "Integracion CSV",
        StringComparison.OrdinalIgnoreCase)
        ? selectedDirectory
        : Path.Combine(selectedDirectory, "Integracion CSV");
    var installedExecutable = Path.Combine(
        fullInstallationDirectory,
        "CsvIntegrationService.exe");
    var configurationDirectory = Path.Combine(fullInstallationDirectory, "Configuracion");
    var inputDirectory = Path.Combine(fullInstallationDirectory, "Entrada");
    var outputDirectory = Path.Combine(fullInstallationDirectory, "Salida");

    Directory.CreateDirectory(fullInstallationDirectory);
    Directory.CreateDirectory(configurationDirectory);
    Directory.CreateDirectory(inputDirectory);
    Directory.CreateDirectory(outputDirectory);

    if (!string.Equals(sourceExecutable, installedExecutable, StringComparison.OrdinalIgnoreCase))
        File.Copy(sourceExecutable, installedExecutable, overwrite: true);

    var configuration = new
    {
        Integracion = new
        {
            RutaArchivo = string.Empty,
            RutaEntrada = inputDirectory,
            RutaSalida = outputDirectory,
            ApiUrl = settings.ApiUrl,
            Token = settings.Token,
            IntervaloMinutos = settings.IntervaloMinutos,
            MaxRetries = settings.MaxRetries,
            RetryDelaySeconds = settings.RetryDelaySeconds,
            RequestTimeoutSeconds = settings.RequestTimeoutSeconds
        }
    };
    File.WriteAllText(
        Path.Combine(configurationDirectory, "integracion.json"),
        JsonSerializer.Serialize(configuration, new JsonSerializerOptions { WriteIndented = true }));

    // Allow standard local users to place and manage integration files without
    // requiring administrator privileges after installation.
    RunIcacls(inputDirectory);
    RunIcacls(outputDirectory);

    return installedExecutable;
}

string? GetInstalledExecutablePath()
{
    using var key = Registry.LocalMachine.OpenSubKey(
        $@"SYSTEM\CurrentControlSet\Services\{serviceName}");
    var imagePath = key?.GetValue("ImagePath")?.ToString();
    if (string.IsNullOrWhiteSpace(imagePath))
        return null;

    var expanded = Environment.ExpandEnvironmentVariables(imagePath.Trim());
    if (expanded.StartsWith('"'))
    {
        var closingQuote = expanded.IndexOf('"', 1);
        return closingQuote > 1 ? expanded[1..closingQuote] : null;
    }

    var exeIndex = expanded.IndexOf(".exe", StringComparison.OrdinalIgnoreCase);
    return exeIndex >= 0 ? expanded[..(exeIndex + 4)] : expanded;
}

void ShowResult(string message, bool error = false)
{
    Console.WriteLine(message);
    if (!isWindowsService)
        NativeDialog.Show(message, "Integración CSV", error);
}

void ScheduleApplicationRemoval(string executablePath)
{
    var applicationDirectory = Path.GetDirectoryName(executablePath)
        ?? throw new InvalidOperationException("No se pudo determinar la carpeta de la aplicación.");
    var configurationDirectory = Path.Combine(applicationDirectory, "Configuracion");
    var cleanupScript = Path.Combine(
        Path.GetTempPath(),
        $"desinstalar-csv-{Guid.NewGuid():N}.cmd");

    var script = string.Join(Environment.NewLine,
        "@echo off",
        "timeout /t 5 /nobreak >nul",
        $"del /f /q \"{executablePath}\" >nul 2>&1",
        $"rmdir /s /q \"{configurationDirectory}\" >nul 2>&1",
        $"rmdir \"{applicationDirectory}\" >nul 2>&1",
        "del /f /q \"%~f0\" >nul 2>&1");

    File.WriteAllText(cleanupScript, script);
    Process.Start(new ProcessStartInfo("cmd.exe", $"/c \"\"{cleanupScript}\"\"")
    {
        UseShellExecute = false,
        CreateNoWindow = true,
        WindowStyle = ProcessWindowStyle.Hidden
    });
}

// If install/uninstall requested, perform and exit
if (doInstall || doUninstall)
{
    if (!IsAdministrator())
    {
        ShowResult("Se requieren permisos de administrador para instalar o desinstalar el servicio.", true);
        return;
    }

    // get current exe path
    string exePath = Environment.ProcessPath
        ?? throw new InvalidOperationException("No se pudo determinar la ruta del ejecutable.");

    if (doInstall)
    {
        var serviceExecutable = exePath;
        if (useInstallationWizard)
        {
            var selectedDirectory = SelectInstallationDirectory();
            if (string.IsNullOrWhiteSpace(selectedDirectory))
                return;

            var apiSettings = SelectApiSettings();
            if (apiSettings is null)
                return;

            try
            {
                serviceExecutable = PrepareInstallation(
                    exePath,
                    selectedDirectory,
                    apiSettings);
            }
            catch (Exception ex)
            {
                ShowResult($"No se pudieron preparar los archivos de instalación.\n\n{ex.Message}", true);
                return;
            }
        }

        Console.WriteLine($"Instalando el servicio '{serviceName}' desde: {serviceExecutable}");
        var createResult = RunSc($"create {serviceName} binPath= \"{serviceExecutable}\" start= auto");
        if (createResult != 0)
        {
            ShowResult("No se pudo instalar el servicio. Revise la salida mostrada por Windows.", true);
            return;
        }

        RunSc($"description {serviceName} \"Servicio de integración y envío de archivos\"");
        var startResult = RunSc($"start {serviceName}");
        if (startResult != 0)
        {
            ShowResult("El servicio fue registrado, pero Windows no pudo iniciarlo. Revise la configuración y el Visor de eventos.", true);
            return;
        }

        ShowResult(
            "Instalación completada.\n\n" +
            "El servicio quedó registrado en Windows, configurado para inicio automático y actualmente está en ejecución.\n\n" +
            $"Copie los archivos Excel o CSV en:\n{Path.Combine(Path.GetDirectoryName(serviceExecutable)!, "Entrada")}");
    }

    if (doUninstall)
    {
        var installedExecutable = GetInstalledExecutablePath();
        Console.WriteLine($"Desinstalando el servicio '{serviceName}'");
        RunSc($"stop {serviceName}");
        var deleteResult = RunSc($"delete {serviceName}");
        if (deleteResult != 0)
        {
            ShowResult("No se pudo eliminar el servicio de Windows. Los archivos se conservarán.", true);
            return;
        }

        ShowResult(
            "Desinstalación completada.\n\n" +
            "El servicio fue eliminado de Windows. El programa y su configuración se eliminarán al cerrar este mensaje.\n\n" +
            "Las carpetas Entrada y Salida se conservarán para proteger sus archivos.");

        if (!string.IsNullOrWhiteSpace(installedExecutable) &&
            string.Equals(
                Path.GetFileName(installedExecutable),
                "CsvIntegrationService.exe",
                StringComparison.OrdinalIgnoreCase))
        {
            ScheduleApplicationRemoval(installedExecutable);
        }
    }

    return;
}

var host = Host.CreateDefaultBuilder(args)
    .ConfigureAppConfiguration((context, config) =>
    {
        // Always read the editable configuration from a dedicated directory next
        // to the published executable. A Windows Service normally starts in
        // C:\Windows\System32, so relative paths must be based on the executable.
        var executableDirectory = AppContext.BaseDirectory;
        config.SetBasePath(executableDirectory);
        config.AddJsonFile(
            Path.Combine("Configuracion", "integracion.json"),
            optional: false,
            reloadOnChange: true);
    })
    .ConfigureServices((context, services) =>
    {
        services.AddHttpClient();
        // Bind Integracion settings from configuration
        services.Configure<IntegracionOptions>(
            context.Configuration.GetSection("Integracion"));
        services.AddHostedService<Worker>();
    })
    .UseWindowsService()
    .Build();

host.Run();

internal static class NativeDialog
{
    private const uint Ok = 0x00000000;
    private const uint YesNo = 0x00000004;
    private const uint IconInformation = 0x00000040;
    private const uint IconQuestion = 0x00000020;
    private const uint IconError = 0x00000010;
    private const int Yes = 6;

    [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern int MessageBox(nint hWnd, string text, string caption, uint type);

    public static bool Confirm(string message, string title) =>
        MessageBox(0, message, title, YesNo | IconQuestion) == Yes;

    public static void Show(string message, string title, bool error) =>
        MessageBox(0, message, title, Ok | (error ? IconError : IconInformation));
}

internal sealed record InstallationSettings(
    string ApiUrl,
    string Token,
    int IntervaloMinutos,
    int MaxRetries,
    int RetryDelaySeconds,
    int RequestTimeoutSeconds);

internal sealed class ApiSettingsDialog : Form
{
    private readonly TextBox _apiUrl = new()
    {
        Text = "https://api.irbiscontrol.app/registros",
        Dock = DockStyle.Fill
    };

    private readonly TextBox _token = new()
    {
        Dock = DockStyle.Fill,
        UseSystemPasswordChar = true
    };

    private readonly CheckBox _useToken = new()
    {
        Text = "Configurar token ahora",
        Checked = true,
        AutoSize = true
    };

    private readonly NumericUpDown _intervaloMinutos = new() { Minimum = 1, Maximum = 1440, Value = 1, Dock = DockStyle.Left, Width = 100 };
    private readonly NumericUpDown _maxRetries = new() { Minimum = 1, Maximum = 10, Value = 3, Dock = DockStyle.Left, Width = 100 };
    private readonly NumericUpDown _retryDelaySeconds = new() { Minimum = 1, Maximum = 3600, Value = 5, Dock = DockStyle.Left, Width = 100 };
    private readonly NumericUpDown _requestTimeoutSeconds = new() { Minimum = 1, Maximum = 3600, Value = 30, Dock = DockStyle.Left, Width = 100 };

    public string ApiUrl => _apiUrl.Text.Trim();
    public string Token => _token.Text.Trim();
    public bool UseToken => _useToken.Checked;
    public int IntervaloMinutos => decimal.ToInt32(_intervaloMinutos.Value);
    public int MaxRetries => decimal.ToInt32(_maxRetries.Value);
    public int RetryDelaySeconds => decimal.ToInt32(_retryDelaySeconds.Value);
    public int RequestTimeoutSeconds => decimal.ToInt32(_requestTimeoutSeconds.Value);

    public ApiSettingsDialog()
    {
        Text = "Configuración de la integración";
        Width = 650;
        Height = 415;
        StartPosition = FormStartPosition.CenterScreen;
        FormBorderStyle = FormBorderStyle.FixedDialog;
        MaximizeBox = false;
        MinimizeBox = false;

        var okButton = new Button { Text = "Instalar", DialogResult = DialogResult.OK, AutoSize = true };
        var cancelButton = new Button { Text = "Cancelar", DialogResult = DialogResult.Cancel, AutoSize = true };
        AcceptButton = okButton;
        CancelButton = cancelButton;

        var buttons = new FlowLayoutPanel
        {
            Dock = DockStyle.Fill,
            FlowDirection = FlowDirection.RightToLeft,
            AutoSize = true
        };
        buttons.Controls.Add(okButton);
        buttons.Controls.Add(cancelButton);

        var layout = new TableLayoutPanel
        {
            Dock = DockStyle.Fill,
            Padding = new Padding(12),
            ColumnCount = 2,
            RowCount = 9
        };
        layout.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
        layout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
        layout.Controls.Add(new Label { Text = "Endpoint:", AutoSize = true, Anchor = AnchorStyles.Left }, 0, 0);
        layout.Controls.Add(_apiUrl, 1, 0);
        layout.Controls.Add(new Label { Text = "Token Bearer:", AutoSize = true, Anchor = AnchorStyles.Left }, 0, 1);
        layout.Controls.Add(_token, 1, 1);
        layout.Controls.Add(_useToken, 1, 2);
        layout.Controls.Add(new Label { Text = "Revisar archivos cada (min):", AutoSize = true, Anchor = AnchorStyles.Left }, 0, 3);
        layout.Controls.Add(_intervaloMinutos, 1, 3);
        layout.Controls.Add(new Label { Text = "Intentos por envío:", AutoSize = true, Anchor = AnchorStyles.Left }, 0, 4);
        layout.Controls.Add(_maxRetries, 1, 4);
        layout.Controls.Add(new Label { Text = "Espera entre reintentos (seg):", AutoSize = true, Anchor = AnchorStyles.Left }, 0, 5);
        layout.Controls.Add(_retryDelaySeconds, 1, 5);
        layout.Controls.Add(new Label { Text = "Tiempo máximo de solicitud (seg):", AutoSize = true, Anchor = AnchorStyles.Left }, 0, 6);
        layout.Controls.Add(_requestTimeoutSeconds, 1, 6);
        layout.Controls.Add(new Label
        {
            Text = "Puede dejar el token sin configurar para endpoints sin autenticación. Todos los valores pueden modificarse después en Configuracion\\integracion.json.",
            AutoSize = true,
            ForeColor = System.Drawing.Color.DimGray
        }, 1, 7);
        layout.Controls.Add(buttons, 1, 8);
        Controls.Add(layout);

        _useToken.CheckedChanged += (_, _) =>
        {
            _token.Enabled = _useToken.Checked;
            if (!_useToken.Checked) _token.Clear();
        };

        okButton.Click += (_, _) =>
        {
            if (!Uri.TryCreate(ApiUrl, UriKind.Absolute, out var uri) || uri.Scheme != Uri.UriSchemeHttps)
            {
                MessageBox.Show("Ingrese una dirección HTTPS válida.", Text, MessageBoxButtons.OK, MessageBoxIcon.Warning);
                DialogResult = DialogResult.None;
                return;
            }

            if (UseToken && string.IsNullOrWhiteSpace(Token))
            {
                MessageBox.Show("Ingrese el token Bearer de la integración.", Text, MessageBoxButtons.OK, MessageBoxIcon.Warning);
                DialogResult = DialogResult.None;
            }
        };
    }
}
