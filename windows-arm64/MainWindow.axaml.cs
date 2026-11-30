using Avalonia.Controls;
using Avalonia.Interactivity;
using Avalonia.Threading;

namespace OmniRCM.Diagnostics;

public partial class MainWindow : Window
{
    private readonly DispatcherTimer _pollTimer = new() { Interval = TimeSpan.FromSeconds(2) };

    public MainWindow()
    {
        InitializeComponent();
        _pollTimer.Tick += (_, _) => RefreshDeviceStatus();
    }

    protected override void OnOpened(EventArgs e)
    {
        base.OnOpened(e);
        RefreshDeviceStatus();
        _pollTimer.Start();
    }

    protected override void OnClosed(EventArgs e)
    {
        _pollTimer.Stop();
        base.OnClosed(e);
    }

    private void OnRefresh(object? sender, RoutedEventArgs e) => RefreshDeviceStatus();

    private void RefreshDeviceStatus()
    {
        var (present, result) = UsbDevices.CheckRcmPresence();
        var (status, details) = (present, result) switch
        {
            (_, not 0) => ("Windows couldn’t check USB devices", $"Plug and Play error 0x{result:X2}. Try refreshing."),
            (true, _) => ("RCM device detected", "Windows sees the NVIDIA APX USB device."),
            _ => ("No RCM device detected", "Connect a Switch in RCM using a USB data cable.")
        };

        if (DeviceStatus.Text != status)
        {
            DeviceStatus.Text = status;
            DeviceDetails.Text = details;
        }

        LastChecked.Text = $"Checked at {DateTime.Now:T}";
    }
}
