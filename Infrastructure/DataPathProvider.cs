namespace Infrastructure;

public interface IDataPathProvider
{
    string DataRoot { get; }
}

public sealed class DataPathProvider : IDataPathProvider
{
    public string DataRoot { get; }

    /// <param name="configuredPath">
    /// Where the Data directory lives, for a published release. Left empty in development, where it is the Data
    /// folder next to the solution file.
    /// </param>
    public DataPathProvider(string? configuredPath = null)
    {
        DataRoot = string.IsNullOrWhiteSpace(configuredPath)
            ? FindSolutionDataRoot()
            : Path.GetFullPath(configuredPath);
        Directory.CreateDirectory(DataRoot);
    }

    private static string FindSolutionDataRoot()
    {
        var directory = new DirectoryInfo(AppContext.BaseDirectory);

        while (directory is not null && directory.GetFiles("*.sln").Length == 0)
        {
            directory = directory.Parent;
        }

        if (directory is null)
        {
            throw new InvalidOperationException(
                "Could not locate the solution root (no .sln file found in any parent directory) to resolve the Data directory. Set DataPath when running a published release.");
        }

        return Path.Combine(directory.FullName, "Data");
    }
}
