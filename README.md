# AutoPilot Hardware Hash Collection

> Streamlined tools for collecting Windows AutoPilot hardware hashes — run on a physical device during OOBE **or** remotely from a Hyper-V host against a named VM.

## 🚀 Overview

Production-ready tools for IT professionals to collect Windows AutoPilot hardware hashes. Two collection methods are provided:

| Tool | Use Case |
|---|---|
| `AutoPilotHWID-Collection.bat` | Run **on the device** (physical or VM) during OOBE or from Windows |
| `Get-HyperV-AutopilotHash.ps1` / `.bat` | Run **from your local machine** against a named Hyper-V VM — no USB or OOBE required |

## ✨ Key Features

- ✅ **Zero Configuration** - Auto-installs all dependencies (NuGet, Get-WindowsAutopilotInfo)
- ✅ **Auto-Elevation** - Automatically requests administrator privileges via UAC
- ✅ **Serial Number Detection** - Automatically appends device serial numbers to filenames
- ✅ **Dual Backup** - On-device script saves to both `C:\HWID` and USB drive with organized folders
- ✅ **Hyper-V Remote Collection** - Connect to any running VM by name from your host machine
- ✅ **CSV Copied Locally** - Hyper-V script copies CSV directly to your Desktop (no USB needed)
- ✅ **Clean Output** - Professional, color-coded interface with minimal clutter
- ✅ **OOBE-Friendly** - On-device script designed for use during Windows setup (Shift+F10)
- ✅ **Internet Required** - Downloads latest collection tools from PowerShell Gallery

## 📦 What's Included

- **AutoPilotHWID-Collection.bat** - On-device collection script (OOBE / USB method)
- **Get-HyperV-AutopilotHash.ps1** - Hyper-V remote collection script (run from host)
- **Get-HyperV-AutopilotHash.bat** - BAT launcher for the Hyper-V script
- **README-AutoPilot.txt** - Plain text instructions for printing
- **AutoPilotHWID-Collection-SourceCode.txt** - Source code reference for the on-device script

## 🔧 Requirements

### On-Device Script (`AutoPilotHWID-Collection.bat`)
- Windows 10/11 (OOBE or any Windows environment)
- Internet connection (for downloading collection tools)
- USB drive (optional, for automatic backup)
- Administrator privileges (script auto-elevates)

### Hyper-V Script (`Get-HyperV-AutopilotHash.ps1`)
- Hyper-V host running Windows 10/11 or Windows Server
- Hyper-V PowerShell module installed on the host
- Target VM must be **running** Windows 10/11
- Target VM must have an internet connection
- Local administrator credentials for the target VM
- Administrator privileges on the host (script auto-elevates)

## 📋 Quick Start

### Method A — On a physical device or inside a VM (OOBE)

1. **Copy `AutoPilotHWID-Collection.bat` to USB drive**
2. **During Windows OOBE:** Press `Shift + F10`
3. **Run:** `d:` → `Auto` + `Tab` → `Enter`
4. **Wait 1-2 minutes** for collection
5. **Upload CSV** to Intune portal

### Method B — From your local machine targeting a Hyper-V VM

1. **Open PowerShell as Administrator** on the Hyper-V host
2. **Run:**
   ```powershell
   .\Get-HyperV-AutopilotHash.ps1 -VMName "YourVMName"
   ```
   Or double-click **`Get-HyperV-AutopilotHash.bat`** (prompts for VM name interactively)
3. **Enter VM credentials** when prompted
4. **Wait 1-3 minutes** — the script installs tools inside the VM and collects the hash
5. **CSV is saved to your Desktop** automatically and the folder opens
6. **Upload CSV** to Intune portal

See [README-AutoPilot.txt](README-AutoPilot.txt) for detailed instructions on the on-device method.

## 📂 Output Structure

### On-Device Script
```
Local:  C:\HWID\AutoPilotHWID_[SerialNumber].csv
USB:    D:\AutoPilot_[SerialNumber]\AutoPilotHWID_[SerialNumber].csv
```

### Hyper-V Script (saved to host machine)
```
Desktop: %USERPROFILE%\Desktop\AutoPilotHWID_[SerialNumber].csv
```

**Example:**
```
D:\AutoPilot_MZ00EERC\AutoPilotHWID_MZ00EERC.csv
C:\Users\Admin\Desktop\AutoPilotHWID_MZ00EERC.csv
```

## 🎬 How the Hyper-V Script Works

1. Verifies the Hyper-V module is available on the host
2. Lists running VMs and accepts a VM name (parameter or interactive prompt)
3. Prompts for local administrator credentials for the target VM
4. Connects to the VM using **PowerShell Direct** (`Invoke-Command -VMName`) — no network configuration needed
5. Inside the VM: creates workspace, installs NuGet + Get-WindowsAutopilotInfo, collects hardware hash
6. Returns the CSV content to the host over the PowerShell Direct channel
7. Saves the CSV to the specified output path on the host (default: Desktop)
8. Opens the output folder automatically

## 🎬 How the On-Device Script Works

1. Auto-elevates to administrator privileges
2. Creates workspace directory
3. Retrieves device serial number from BIOS
4. Installs NuGet provider from PowerShell Gallery
5. Downloads Get-WindowsAutopilotInfo script
6. Collects hardware hash and device information
7. Saves CSV with serial number in filename
8. Backs up to USB drive in organized folder
9. Opens folder for easy access

## 🛠️ Technical Details

### On-Device Script
- **Language:** Batch Script (CMD) wrapping PowerShell
- **Dependencies:** PowerShell 5.1+, NuGet, Get-WindowsAutopilotInfo
- **Execution Policy:** Bypass (auto-configured)
- **Scope:** System-wide installation (AllUsers)
- **Silent Mode:** Warnings and verbose output suppressed

### Hyper-V Script
- **Language:** PowerShell 5.1+
- **Transport:** PowerShell Direct (`Invoke-Command -VMName`) — works without a network connection between host and VM
- **Dependencies on host:** Hyper-V PowerShell module
- **Dependencies inside VM:** NuGet, Get-WindowsAutopilotInfo (auto-installed)
- **Output:** CSV copied back to host via PowerShell pipeline (no file share or USB needed)

## 📖 Documentation

### On-Device Script
- **Method 1:** Direct CMD (standard OOBE usage)
- **Method 2:** Run Dialog (keyboard issues workaround)
- **Method 3:** Explorer (mouse-only alternative)
- **Troubleshooting:** Common issues and solutions
- **Next Steps:** Upload instructions for Intune portal

### Hyper-V Script Parameters

| Parameter | Required | Default | Description |
|---|---|---|---|
| `-VMName` | No | (prompts) | Name of the Hyper-V VM |
| `-OutputPath` | No | Desktop | Local folder to save the CSV |

## 🤝 Contributing

Contributions welcome! Please:
- Test on physical hardware and VMs
- Document any OOBE edge cases
- Submit issues for bugs or feature requests
- Include device models and Windows versions in reports

## 🙏 Acknowledgments

- Built using Microsoft's [Get-WindowsAutopilotInfo](https://www.powershellgallery.com/packages/Get-WindowsAutopilotInfo/) script
- Designed for Microsoft Intune Windows Autopilot deployment


**Made with ❤️ for IT Professionals**
