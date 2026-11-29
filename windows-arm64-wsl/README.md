# OmniRCM on Windows on ARM (ARM64)

The Windows release (`OmniRCM-win-x64.exe`) can't install its driver on ARM64 PCs
(Snapdragon / Surface Pro X / Copilot+ PCs, etc.). It installs the **libusbK**
kernel driver, and libusbK.sys has no ARM64 build
([mcuee/libusbk#40](https://github.com/mcuee/libusbk/issues/40)). Windows on ARM
can emulate x64 apps but can't load x64 kernel drivers, so **Install Driver**
always fails there.

This folder runs the official **`OmniRCM-linux-arm64`** build inside **WSL 2**
instead, and passes the Switch's USB connection through to WSL with
[usbipd-win](https://github.com/dorssel/usbipd-win). Linux talks to the Switch
through libusb, so no Windows driver needs to be installed.

## Requirements

- Windows 11 on ARM64 with **WSL 2** and an ARM64 distro (default: `Ubuntu`)
  ```powershell
  wsl --install -d Ubuntu
  ```
- **usbipd-win**
  ```powershell
  winget install --id dorssel.usbipd-win
  ```
- WSLg (built into current WSL) to show the OmniRCM window.

## Usage

1. [Put your Switch in RCM](https://switch.hacks.guide/user_guide/rcm/entering_rcm)
   and plug it into your PC via USB.
2. Double-click **`Start-OmniRCM.cmd`**.
   - **First run:** it installs OmniRCM inside WSL by running `setup-wsl.sh`. That
     script downloads the latest release, checks its SHA-256, installs libusb and
     the X11 libraries, and adds the udev rule OmniRCM checks for
     (`/etc/udev/rules.d/70-switch.rules`). It may ask for your WSL sudo password.
   - **Also on first run:** Windows shows an admin prompt so `usbipd` can add a
     policy that lets it share the Switch's RCM device (`0955:7321`) with WSL on
     any USB port. After that it won't ask again.
3. In OmniRCM, choose a payload and click **Inject Payload**. You don't need the
   in-app **Install Driver** button here.

While OmniRCM is open, the Switch is attached to WSL and re-attached
automatically if it's re-plugged. Closing OmniRCM hands it back to Windows.

### Options

```powershell
.\Start-OmniRCM.cmd -Distro Ubuntu-24.04   # use a different WSL distro
.\Start-OmniRCM.cmd -Update                # re-download the latest OmniRCM release
```

## Troubleshooting

| Symptom | Check |
|---|---|
| Stuck on "Waiting for the Switch..." | `usbipd list` should show `0955:7321  APX`. If it doesn't, the Switch isn't in RCM, or the cable is charge-only. |
| OmniRCM opens but doesn't see the Switch | `usbipd list` should show APX as **Attached**. If not, check `usbipd policy list` shows `Allow AutoBind 0955:7321`, then run `usbipd attach --wsl --hardware-id 0955:7321` and read the error. |
| No window appears | Run `wsl --update`, then `wsl --shutdown`, and try again (WSLg). |
| "not aarch64" from setup | Your WSL distro is x64 under emulation. Install a native ARM64 distro. |
