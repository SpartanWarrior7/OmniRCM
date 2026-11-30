# OmniRCM Diagnostics for Windows ARM64

OmniRCM Diagnostics shows whether Windows currently detects a Nintendo Switch in USB recovery mode (RCM). It checks the Windows Plug and Play device list for the NVIDIA APX device every two seconds. Use **Refresh** to check immediately.

The app is read-only and requires Windows 11 on ARM64. It runs without WSL, administrator access, or a separate .NET runtime installation. Payload injection and driver installation are outside the scope of this app.

## Build from source

With the .NET 10 SDK installed, run this command from the repository root in PowerShell.

```powershell
dotnet publish windows-arm64/OmniRCM.Diagnostics.csproj -c Release -o artifacts/windows-arm64 -p:RestoreSources=https://api.nuget.org/v3/index.json
```

Run `OmniRCM-Diagnostics-win-arm64.exe` from the output folder.
