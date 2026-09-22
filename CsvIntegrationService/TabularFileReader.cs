using System.Globalization;
using System.Text;
using System.Text.RegularExpressions;
using ClosedXML.Excel;
using Microsoft.VisualBasic.FileIO;

namespace CsvIntegrationService;

public static partial class TabularFileReader
{
    public static IEnumerable<Dictionary<string, object?>> ReadRows(string path)
    {
        var extension = Path.GetExtension(path).ToLowerInvariant();
        return extension switch
        {
            ".xlsx" or ".xlsm" => ReadExcel(path),
            ".csv" => ReadDelimited(path, DetectDelimiter(path)),
            ".tsv" => ReadDelimited(path, "\t"),
            _ => throw new NotSupportedException($"Formato no soportado: {extension}")
        };
    }

    private static IEnumerable<Dictionary<string, object?>> ReadExcel(string path)
    {
        using var workbook = new XLWorkbook(path);
        var worksheet = workbook.Worksheets.FirstOrDefault()
            ?? throw new InvalidDataException("El archivo Excel no contiene hojas.");
        var used = worksheet.RangeUsed();
        if (used is null)
            yield break;

        var firstColumn = used.RangeAddress.FirstAddress.ColumnNumber;
        var lastColumn = used.RangeAddress.LastAddress.ColumnNumber;
        var firstRow = used.RangeAddress.FirstAddress.RowNumber;
        var lastRow = used.RangeAddress.LastAddress.RowNumber;
        var scanLastRow = Math.Min(lastRow, firstRow + 19);
        var headerRow = Enumerable.Range(firstRow, scanLastRow - firstRow + 1)
            .Select(row => new
            {
                Row = row,
                NonEmpty = Enumerable.Range(firstColumn, lastColumn - firstColumn + 1)
                    .Count(column => !worksheet.Cell(row, column).IsEmpty())
            })
            .OrderByDescending(candidate => candidate.NonEmpty)
            .ThenBy(candidate => candidate.Row)
            .First();

        var headers = CreateHeaders(
            Enumerable.Range(firstColumn, lastColumn - firstColumn + 1)
                .Select(column => worksheet.Cell(headerRow.Row, column).GetString()));

        for (var row = headerRow.Row + 1; row <= lastRow; row++)
        {
            var cells = Enumerable.Range(firstColumn, lastColumn - firstColumn + 1)
                .Select(column => worksheet.Cell(row, column))
                .ToArray();
            if (cells.All(cell => cell.IsEmpty()))
                continue;

            var record = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase);
            for (var index = 0; index < headers.Count; index++)
                record[headers[index]] = ConvertCell(cells[index], headers[index]);
            yield return record;
        }
    }

    private static IEnumerable<Dictionary<string, object?>> ReadDelimited(
        string path,
        string delimiter)
    {
        using var parser = new TextFieldParser(path, Encoding.UTF8)
        {
            TextFieldType = FieldType.Delimited,
            HasFieldsEnclosedInQuotes = true,
            TrimWhiteSpace = true
        };
        parser.SetDelimiters(delimiter);

        string[]? rawHeaders = null;
        while (!parser.EndOfData && rawHeaders is null)
        {
            var candidate = parser.ReadFields();
            if (candidate is not null && candidate.Any(value => !string.IsNullOrWhiteSpace(value)))
                rawHeaders = candidate;
        }

        if (rawHeaders is null)
            yield break;

        var headers = CreateHeaders(rawHeaders);
        while (!parser.EndOfData)
        {
            var values = parser.ReadFields() ?? [];
            if (values.All(string.IsNullOrWhiteSpace))
                continue;

            var record = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase);
            for (var index = 0; index < headers.Count; index++)
                record[headers[index]] = ConvertText(
                    index < values.Length ? values[index] : null,
                    headers[index]);
            yield return record;
        }
    }

    private static List<string> CreateHeaders(IEnumerable<string> rawHeaders)
    {
        var headers = new List<string>();
        var used = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        var column = 0;

        foreach (var rawHeader in rawHeaders)
        {
            column++;
            var baseName = NormalizeHeader(rawHeader, column);
            var name = baseName;
            var suffix = 2;
            while (!used.Add(name))
                name = $"{baseName}_{suffix++}";
            headers.Add(name);
        }

        return headers;
    }

    private static string NormalizeHeader(string? value, int column)
    {
        if (string.IsNullOrWhiteSpace(value))
            return $"columna_{column}";

        var normalized = value.Trim().Normalize(NormalizationForm.FormD);
        var withoutAccents = new string(normalized
            .Where(character => CharUnicodeInfo.GetUnicodeCategory(character) != UnicodeCategory.NonSpacingMark)
            .ToArray());
        var snakeCase = InvalidHeaderCharacters().Replace(withoutAccents.ToLowerInvariant(), "_").Trim('_');
        return string.IsNullOrWhiteSpace(snakeCase) ? $"columna_{column}" : snakeCase;
    }

    private static object? ConvertCell(IXLCell cell, string header)
    {
        if (cell.IsEmpty())
            return null;

        if (header == "fecha")
        {
            if (cell.DataType == XLDataType.DateTime)
                return cell.GetDateTime().ToString("dd-MM-yyyy", CultureInfo.InvariantCulture);
            return NormalizeDate(cell.GetFormattedString());
        }

        if (header == "hora")
        {
            if (cell.DataType == XLDataType.TimeSpan)
                return DateTime.Today.Add(cell.GetTimeSpan()).ToString("HH:mm", CultureInfo.InvariantCulture);
            if (cell.DataType == XLDataType.DateTime)
                return cell.GetDateTime().ToString("HH:mm", CultureInfo.InvariantCulture);
            return NormalizeTime(cell.GetFormattedString());
        }

        return cell.DataType switch
        {
            XLDataType.Boolean => cell.GetBoolean(),
            XLDataType.Number => ToBestNumber(cell.GetDouble()),
            XLDataType.DateTime => cell.GetDateTime().ToString("dd-MM-yyyy", CultureInfo.InvariantCulture),
            XLDataType.TimeSpan => cell.GetTimeSpan().ToString(@"hh\:mm"),
            XLDataType.Text => ConvertText(cell.GetString(), header),
            _ => cell.GetFormattedString()
        };
    }

    private static object? ConvertText(string? value, string header)
    {
        if (string.IsNullOrWhiteSpace(value))
            return null;
        var trimmed = value.Trim();
        if (header == "fecha")
            return NormalizeDate(trimmed);
        if (header == "hora")
            return NormalizeTime(trimmed);
        if (bool.TryParse(trimmed, out var boolean))
            return boolean;
        if (long.TryParse(trimmed, NumberStyles.Integer, CultureInfo.InvariantCulture, out var integer))
            return integer;
        if (double.TryParse(trimmed, NumberStyles.Float, CultureInfo.InvariantCulture, out var number))
            return ToBestNumber(number);
        return trimmed;
    }

    private static object ToBestNumber(double number) =>
        number >= long.MinValue && number <= long.MaxValue && number == Math.Truncate(number)
            ? (long)number
            : number;

    private static string NormalizeDate(string value) =>
        DateTime.TryParse(value, CultureInfo.GetCultureInfo("es-CO"), DateTimeStyles.None, out var date)
            ? date.ToString("dd-MM-yyyy", CultureInfo.InvariantCulture)
            : value;

    private static string NormalizeTime(string value) =>
        DateTime.TryParse(value, CultureInfo.GetCultureInfo("es-CO"), DateTimeStyles.None, out var time)
            ? time.ToString("HH:mm", CultureInfo.InvariantCulture)
            : value;

    private static string DetectDelimiter(string path)
    {
        var firstLine = File.ReadLines(path).FirstOrDefault(line => !string.IsNullOrWhiteSpace(line)) ?? string.Empty;
        return new[] { ",", ";", "\t", "|" }
            .OrderByDescending(delimiter => firstLine.Count(character => character == delimiter[0]))
            .First();
    }

    [GeneratedRegex("[^a-zA-Z0-9]+")]
    private static partial Regex InvalidHeaderCharacters();
}
