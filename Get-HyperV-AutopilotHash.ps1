<#
.SYNOPSIS
    Collects Windows Autopilot hardware hash from a named Hyper-V VM and saves
    the CSV to the local (host) machine.

.DESCRIPTION
    Runs on the Hyper-V host machine. Connects to the specified VM using
    PowerShell Direct (no network configuration required), installs the
    Get-WindowsAutopilotInfo tool inside the VM, collects the hardware hash,
    and copies the resulting CSV back to the host machine.

.PARAMETER VMName
    The name of the Hyper-V VM to collect the hardware hash from.
    If omitted, the script lists available VMs and prompts for a name.

.PARAMETER OutputPath
    Local folder on the host machine where the CSV will be saved.
    Defaults to the current user's Desktop.

.EXAMPLE
    .\Get-HyperV-AutopilotHash.ps1

.EXAMPLE
    .\Get-HyperV-AutopilotHash.ps1 -VMName "LabVM-01"

.EXAMPLE
    .\Get-HyperV-AutopilotHash.ps1 -VMName "LabVM-01" -OutputPath "C:\AutoPilot"

.NOTES
    Requirements:
      - Must run as Administrator on the Hyper-V host
      - Hyper-V PowerShell module must be installed on the host
      - Target VM must be running Windows 10/11
      - Target VM must have an internet connection (to download collection tools)
      - Valid local administrator credentials for the target VM are required
#>

#Requires -RunAsAdministrator

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$VMName,

    [Parameter(Mandatory = $false)]
    [string]$OutputPath = "$env:USERPROFILE\Desktop"
)

# ============================================================================
# Banner
# ============================================================================

Write-Host ""
Write-Host "============================================================================" -ForegroundColor Cyan
Write-Host "  AutoPilot Hardware Hash Collection - Hyper-V VM" -ForegroundColor Cyan
Write-Host "============================================================================" -ForegroundColor Cyan
Write-Host ""

# ============================================================================
# Step 1 - Verify Hyper-V module is available on the host
# ============================================================================

Write-Host "Step 1: Checking Hyper-V module..." -ForegroundColor Cyan

if (-not (Get-Module -ListAvailable -Name Hyper-V)) {
    Write-Host ""
    Write-Host "  ERROR: Hyper-V PowerShell module not found on this machine." -ForegroundColor Red
    Write-Host "         Install the Hyper-V management tools and try again:" -ForegroundColor Red
    Write-Host "         Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-Management-PowerShell" -ForegroundColor Yellow
    Write-Host ""
    exit 1
}

Import-Module Hyper-V -ErrorAction SilentlyContinue
Write-Host "  Hyper-V module loaded." -ForegroundColor Green
Write-Host ""

# ============================================================================
# Step 2 - Identify the target VM
# ============================================================================

Write-Host "Step 2: Identifying target VM..." -ForegroundColor Cyan

if (-not $VMName) {
    $availableVMs = @(Get-VM -ErrorAction SilentlyContinue)

    if (-not $availableVMs) {
        Write-Host "  No VMs found on this host." -ForegroundColor Yellow
        Write-Host ""
        exit 1
    }

    Write-Host ""
    Write-Host "  Available Hyper-V VMs on this host:" -ForegroundColor Yellow
    Write-Host ""
    Write-Host ("  {0,-4} {1,-30} {2}" -f "#", "VM Name", "State") -ForegroundColor White
    Write-Host ("  {0,-4} {1,-30} {2}" -f "---", "------------------------------", "--------") -ForegroundColor DarkGray

    for ($i = 0; $i -lt $availableVMs.Count; $i++) {
        $stateColor = if ($availableVMs[$i].State -eq 'Running') { 'Green' } else { 'Yellow' }
        Write-Host ("  {0,-4} {1,-30}" -f ($i + 1), $availableVMs[$i].Name) -NoNewline
        Write-Host $availableVMs[$i].State -ForegroundColor $stateColor
    }

    Write-Host ""

    do {
        $selection = Read-Host "  Select a VM by number (1-$($availableVMs.Count)), then press Enter"
        $selectionInt = 0
        $valid = [int]::TryParse($selection, [ref]$selectionInt) -and
                 $selectionInt -ge 1 -and
                 $selectionInt -le $availableVMs.Count
        if (-not $valid) {
            Write-Host "  Invalid selection. Please enter a number between 1 and $($availableVMs.Count)." -ForegroundColor Red
        }
    } until ($valid)

    $VMName = $availableVMs[$selectionInt - 1].Name
    Write-Host "  Selected: $VMName" -ForegroundColor Green
    Write-Host ""
}

$vm = Get-VM -Name $VMName -ErrorAction SilentlyContinue
if (-not $vm) {
    Write-Host "  ERROR: VM '$VMName' was not found on this host." -ForegroundColor Red
    exit 1
}

if ($vm.State -ne 'Running') {
    Write-Host "  ERROR: VM '$VMName' is not running (current state: $($vm.State))." -ForegroundColor Red
    Write-Host "         Please start the VM and try again." -ForegroundColor Red
    exit 1
}

Write-Host "  VM found: $VMName  (State: $($vm.State))" -ForegroundColor Green
Write-Host ""

# ============================================================================
# Step 3 - Prompt for VM credentials
# ============================================================================

Write-Host "Step 3: VM credentials required..." -ForegroundColor Cyan
Write-Host "  Enter the local administrator credentials for VM: $VMName" -ForegroundColor Yellow
Write-Host ""

$credential = Get-Credential -Message "Local administrator credentials for VM: $VMName"

if (-not $credential) {
    Write-Host "  ERROR: No credentials provided." -ForegroundColor Red
    exit 1
}

# ============================================================================
# Step 4 - Collect hardware hash inside the VM via PowerShell Direct
# ============================================================================

Write-Host ""
Write-Host "Step 4: Connecting to VM via PowerShell Direct..." -ForegroundColor Cyan
Write-Host "  (This may take 1-3 minutes while tools are downloaded inside the VM)" -ForegroundColor Yellow
Write-Host ""

try {
    $result = Invoke-Command -VMName $VMName -Credential $credential -ScriptBlock {

        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

            # Create workspace inside the VM
            New-Item -Type Directory -Path "C:\HWID" -Force | Out-Null
            Set-Location "C:\HWID"
            $env:Path += ";C:\Program Files\WindowsPowerShell\Scripts"

            # Retrieve serial number for the output filename
            $serialNumber = (Get-CimInstance -ClassName Win32_BIOS).SerialNumber
            $outputFile   = "C:\HWID\AutoPilotHWID_$serialNumber.csv"

            Write-Host "    VM Serial Number : $serialNumber" -ForegroundColor Cyan

            Write-Host "    Installing NuGet provider..." -ForegroundColor Yellow
            Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force |
                Out-Null

            Write-Host "    Installing Get-WindowsAutopilotInfo..." -ForegroundColor Yellow
            Install-Script -Name Get-WindowsAutopilotInfo `
                -Scope AllUsers -Force -Confirm:$false `
                -WarningAction SilentlyContinue | Out-Null

            Write-Host "    Collecting hardware hash..." -ForegroundColor Yellow
            Get-WindowsAutopilotInfo.ps1 -OutputFile $outputFile `
                -WarningAction SilentlyContinue 2>&1 | Out-Null

            if (-not (Test-Path $outputFile)) {
                throw "CSV file was not created. Verify the VM has internet access."
            }

            # Return the CSV content and serial number to the host
            [PSCustomObject]@{
                Success      = $true
                SerialNumber = $serialNumber
                CsvContent   = Get-Content -Path $outputFile -Raw
            }

        } catch {
            [PSCustomObject]@{
                Success = $false
                Error   = $_.Exception.Message
            }
        }

    } -ErrorAction Stop

} catch {
    Write-Host ""
    Write-Host "  ERROR: Could not connect to VM '$VMName' via PowerShell Direct." -ForegroundColor Red
    Write-Host "         $_" -ForegroundColor Red
    Write-Host ""
    Write-Host "  Common causes:" -ForegroundColor Yellow
    Write-Host "    - Incorrect credentials" -ForegroundColor Yellow
    Write-Host "    - Windows PowerShell remoting not enabled inside the VM" -ForegroundColor Yellow
    Write-Host "    - VM is still booting (wait a moment and retry)" -ForegroundColor Yellow
    Write-Host ""
    exit 1
}

# ============================================================================
# Step 5 - Handle result from VM
# ============================================================================

if (-not $result.Success) {
    Write-Host ""
    Write-Host "  ERROR: Hardware hash collection failed inside the VM." -ForegroundColor Red
    Write-Host "         $($result.Error)" -ForegroundColor Red
    Write-Host ""
    exit 1
}

# ============================================================================
# Step 6 - Save CSV to local machine
# ============================================================================

Write-Host "Step 6: Saving CSV to local machine..." -ForegroundColor Cyan

if (-not (Test-Path $OutputPath)) {
    New-Item -ItemType Directory -Path $OutputPath -Force | Out-Null
}

$localFile = Join-Path $OutputPath "AutoPilotHWID_$($result.SerialNumber).csv"

# Write file preserving original content exactly
[System.IO.File]::WriteAllText($localFile, $result.CsvContent, [System.Text.Encoding]::UTF8)

# ============================================================================
# Summary
# ============================================================================

Write-Host ""
Write-Host "============================================================================" -ForegroundColor Green
Write-Host "  Hardware Hash Collection Complete" -ForegroundColor Green
Write-Host "============================================================================" -ForegroundColor Green
Write-Host ""
Write-Host "  VM Name   : $VMName" -ForegroundColor Cyan
Write-Host "  Serial    : $($result.SerialNumber)" -ForegroundColor Cyan
Write-Host "  Saved to  : $localFile" -ForegroundColor Cyan
Write-Host "  File size : $((Get-Item $localFile).Length) bytes" -ForegroundColor Cyan
Write-Host ""
Write-Host "  Next step: Upload this CSV to Microsoft Intune:" -ForegroundColor Yellow
Write-Host "    https://intune.microsoft.com" -ForegroundColor Yellow
Write-Host "    Devices > Enroll devices > Windows enrollment >" -ForegroundColor Yellow
Write-Host "    Windows Autopilot Deployment Program > Import" -ForegroundColor Yellow
Write-Host ""

# Open output folder on the host
Start-Process explorer.exe -ArgumentList $OutputPath
