using Avalonia;

namespace OmniRCM.Diagnostics;

internal static class Program
{
    [STAThread]
    public static void Main(string[] args) =>
        AppBuilder.Configure<App>()
            .UseWin32()
            .UseSkia()
            .StartWithClassicDesktopLifetime(args);
}
