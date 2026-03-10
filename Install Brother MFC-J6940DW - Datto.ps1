# ================================
# Brother MFC-J6940DW Driver Install
# Datto RMM Deployment Script
# ================================

# Step 1: Define Variables
$DriverName = "Brother MFC-J6940DW Printer"

$SourcePath = $PSScriptRoot
$DestinationPath = "C:\iZan\Drivers\Printers\Brother"

$MsiFile = "brpri20a.msi"
$DatFile = "model007.dat"

$MsiPath = Join-Path $DestinationPath $MsiFile
$LogPath = Join-Path $DestinationPath "installer.log"

$InfPath = "C:\Program Files (x86)\Brother\DriverTemp\I20A\Printer\BRPRI20A.INF"

Write-Host "Starting Brother printer driver deployment..."

# Step 2: Check if driver already exists
Write-Host "Checking if driver already installed..."

$Driver = Get-PrinterDriver -Name $DriverName -ErrorAction SilentlyContinue

if ($Driver) {
    Write-Host "Driver already installed. Exiting."
    exit 0
}

Write-Host "Driver not found. Continuing installation."

# Step 3: Ensure destination folder exists
if (!(Test-Path $DestinationPath)) {
    Write-Host "Creating directory $DestinationPath"
    New-Item -Path $DestinationPath -ItemType Directory -Force | Out-Null
}

# Step 4: Copy Datto-downloaded files
Write-Host "Copying installation files..."

Copy-Item "$SourcePath\$MsiFile" "$MsiPath" -Force
Copy-Item "$SourcePath\$DatFile" "$DestinationPath\$DatFile" -Force

# Step 5: Extract driver from MSI
Write-Host "Extracting Brother driver..."

$MsiArgs = @(
    "/i `"$MsiPath`""
    "/qn"
    "/l*v `"$LogPath`""
    "DRIVERNAME=`"$DriverName`""
    "PRINTERNAME=`"$DriverName`""
)

Start-Process "msiexec.exe" -ArgumentList $MsiArgs -Wait -NoNewWindow

# Step 6: Install driver into Windows driver store
Write-Host "Installing printer driver..."

Start-Process "pnputil.exe" -ArgumentList "/add-driver `"$InfPath`" /install" -Wait -NoNewWindow

# Step 7: Confirm installation
$DriverCheck = Get-PrinterDriver -Name $DriverName -ErrorAction SilentlyContinue

if ($DriverCheck) {
    Write-Host "Driver installed successfully."
    exit 0
}
else {
    Write-Host "Driver installation failed."
    exit 1
}