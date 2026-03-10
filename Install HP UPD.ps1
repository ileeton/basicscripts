# Step 1 Declare Variables
$DownloadURL = "https://ftp.hp.com/pub/softlib/software13/printers/UPD/upd-pcl6-x64-7.9.0.26347.zip"
$ExtractFolder = "C:\Temp\HPUPD"
$ExtractedZipPath = Join-Path $ExtractFolder "Extracted"
$DriverName = "HP Universal Printing PCL 6"
$ZipFilename = "upd-pcl6-x64-7.9.0.26347.zip"
$ZipPath = Join-Path $ExtractFolder $ZipFilename

# Step 2 Create folder
Write-Host "Checking if folder exists: $ExtractFolder" -ForegroundColor Cyan
if (-not (Test-Path $ExtractFolder)) {
    Write-Host "Folder does not exist. Creating: $ExtractFolder" -ForegroundColor Yellow
    New-Item -Path $ExtractFolder -ItemType Directory -Force | Out-Null
} else {
    Write-Host "Folder already exists" -ForegroundColor Green
}

# Step 3 Download HP Universal Print Driver

try
{
$Response = Invoke-WebRequest `
    -Uri $DownloadURL  `
    -OutFile $ZipPath
    $StatusCode = $Response.StatusCode
} catch {
    $StatusCode = $_.Exception.Response.StatusCode.value__
}
Write-Host $StatusCode

# Step 4 Extract inf files
Write-Host "Extracting HP driver installer..." -ForegroundColor Cyan
if (-not (Test-Path $ExtractedZipPath)) {
    Expand-Archive -LiteralPath $ZipPath -DestinationPath $ExtractedZipPath -Force
}

# Step 5 Install inf files
Write-Host "Installing drivers from: $ExtractFolder" -ForegroundColor Cyan
if (-not (Get-PrinterDriver -Name $DriverName -ErrorAction SilentlyContinue)) {
    pnputil /add-driver "$ExtractedZipPath\*.inf" /subdirs /install
}

# Step 6 Register driver in print subsystem
if (-not (Get-PrinterDriver -Name $DriverName -ErrorAction SilentlyContinue)) {
    Write-Host "Registering printer driver: $DriverName" -ForegroundColor Cyan
    Add-PrinterDriver -Name $DriverName
} else {
    Write-Host "Printer driver already exists" -ForegroundColor Cyan
}

Write-Host "Driver installation completed." -ForegroundColor Green

# Step 7 Define sites
$Sites = @{
    "TBALFE-D004" = "192.168.11.0/24"
    "TBALFE-D007" = "192.168.12.0/24"
    "TBALFE-D008"= "192.168.14.0/24"
    "TBALFE-D009"= "192.168.15.0/24"
    "TBALFE-D010"= "192.168.10.0/24"
    "TBALFE-D012"= "192.168.17.0/24"
    "TBALFE-D013"= "192.168.18.0/24"
    # "TBALFE-D014"= "192.168.18.0/24" # Duplicate subnet in operation
    "TBALFE-D015"= "192.168.19.0/24"
    "iZan" = "192.168.20.0/24"
    "TBALFE-D016"= "192.168.21.0/24"
    "TBALFE-D017"= "192.168.22.0/24"
    "Fulbeck" = "192.168.1.0/24"
}

# Step 8 Match the subnet
function Test-IPInSubnet {
    param (
        [string]$IP,
        [string]$Subnet
    )

    $ipBytes = ([System.Net.IPAddress]::Parse($IP)).GetAddressBytes()
    [Array]::Reverse($ipBytes)

    $subnetIP, $prefix = $Subnet -split '/'
    $subnetBytes = ([System.Net.IPAddress]::Parse($subnetIP)).GetAddressBytes()
    [Array]::Reverse($subnetBytes)

    $mask = [uint32]::MaxValue -shl (32 - [int]$prefix)

    $ipInt = [BitConverter]::ToUInt32($ipBytes, 0)
    $subnetInt = [BitConverter]::ToUInt32($subnetBytes, 0)

    return (($ipInt -band $mask) -eq ($subnetInt -band $mask))
}

# Step 9 Identify the site
$CurrentSite = $null

$IP = Get-NetIPAddress -AddressFamily IPv4 |
      Where-Object {
          $_.IPAddress -notlike "169.254*" -and
          $_.PrefixOrigin -ne "WellKnown"
      } |
      Select-Object -ExpandProperty IPAddress -First 1


foreach ($Site in $Sites.Keys) {
    if (Test-IPInSubnet -IP $IP -Subnet $Sites[$Site]) {
        $CurrentSite = $Site
        break
    }
}

if (-not $CurrentSite) {
    Write-Output "No matching site found for IP $IP"
    exit 0
}

Write-Output "Detected site: $CurrentSite"

# Step 10 Select printer based on site
switch ($CurrentSite) {
    "Fulbeck" {
        $PrinterName = "Fulbeck - Office Printer"
        $PrinterIP   = "192.168.1.106"
    }
    "iZan" {
        $PrinterName = "iZan - Office Printer"
        $PrinterIP   = "192.168.20.26"
    }
}

if (-not (Get-PrinterPort -Name "IP_$PrinterIP" -ErrorAction SilentlyContinue)) {
    Add-PrinterPort -Name "IP_$PrinterIP" -PrinterHostAddress $PrinterIP
}

Add-Printer -Name $PrinterName -PortName "IP_$PrinterIP" -DriverName $DriverName
Write-Host "$PrinterName installed successfully" -ForegroundColor Green