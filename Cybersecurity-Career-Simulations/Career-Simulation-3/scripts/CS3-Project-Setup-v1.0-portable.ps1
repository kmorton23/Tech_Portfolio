# ============================================================
# QuickStart Cybersecurity - Career Simulation 3
# Project Directory and Virtual Machine Preparation
# ============================================================

# Portable archive adaptation: use explicitly supplied paths.
param(
    [Parameter(Mandatory = $true)][string]$Root,
    [string]$Downloads = (Join-Path $env:USERPROFILE "Downloads")
)

$ErrorActionPreference = "Stop"

# Define existing project and download locations
$ZipName = "Cybersec-CTF.zip"

$SourceZip = Join-Path $Downloads $ZipName
$FilesDir = Join-Path $Root "Files"
$DestinationZip = Join-Path $FilesDir $ZipName
$ExtractDir = Join-Path $FilesDir "Extracted-CTF"

Clear-Host

Write-Host "============================================" -ForegroundColor Cyan
Write-Host " CAREER SIMULATION 3 - PROJECT SETUP" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

# Verify existing Career Simulation 3 folder
if (!(Test-Path -LiteralPath $Root -PathType Container)) {
    throw "Existing project folder not found: $Root"
}

Write-Host "`n[OK] Existing project directory found." -ForegroundColor Green

# Create required project subdirectories
$Folders = @(
    "01-VM-Deployment",
    "02-Network-Verification",
    "03-Vulnerability-Assessment",
    "04-Exploitation",
    "05-Administrative-Access",
    "06-File-Discovery",
    "07-Security-Recommendations",
    "08-Presentation",
    "09-Recordings",
    "10-Final-Submission",
    "Files"
)

Write-Host "`n[1/5] Creating project directories..." -ForegroundColor Cyan

foreach ($Folder in $Folders) {
    $Path = Join-Path $Root $Folder

    New-Item -ItemType Directory `
        -Path $Path -Force | Out-Null

    Write-Host "  [OK] $Folder" -ForegroundColor Green
}

# Create individual file evidence directories
$EvidenceFolders = @(
    "06-File-Discovery\01-Flag",
    "06-File-Discovery\02-Text-Artifact",
    "06-File-Discovery\03-Image-Artifact",
    "09-Recordings\01-Presentation",
    "09-Recordings\02-Practical-Demonstration"
)

foreach ($Folder in $EvidenceFolders) {
    New-Item -ItemType Directory `
        -Path (Join-Path $Root $Folder) `
        -Force | Out-Null
}

# Move downloaded ZIP archive into Files
Write-Host "`n[2/5] Organizing downloaded archive..." -ForegroundColor Cyan

if (Test-Path -LiteralPath $DestinationZip) {

    Write-Host "  Archive already exists in Files." -ForegroundColor Yellow

} elseif (Test-Path -LiteralPath $SourceZip) {

    Move-Item -LiteralPath $SourceZip `
        -Destination $DestinationZip

    Write-Host "  [OK] Archive moved into Files." -ForegroundColor Green

} else {

    throw "Cybersec-CTF.zip was not found in Downloads or Files."
}

# Extract ZIP archive
Write-Host "`n[3/5] Extracting CTF archive..." -ForegroundColor Cyan

New-Item -ItemType Directory `
    -Path $ExtractDir -Force | Out-Null

Expand-Archive `
    -LiteralPath $DestinationZip `
    -DestinationPath $ExtractDir `
    -Force

Write-Host "  [OK] Archive successfully extracted." -ForegroundColor Green

# Locate OVA virtual machine appliances
Write-Host "`n[4/5] Locating virtual machine appliances..." -ForegroundColor Cyan

$Appliances = @(
    Get-ChildItem `
        -LiteralPath $ExtractDir `
        -Recurse -File -Filter "*.ova"
)

if ($Appliances.Count -gt 0) {

    foreach ($Appliance in $Appliances) {

        $Destination = Join-Path $Root $Appliance.Name

        if (Test-Path -LiteralPath $Destination) {

            Write-Host "  [SKIP] Already exists: $($Appliance.Name)" `
                -ForegroundColor Yellow

        } else {

            Move-Item -LiteralPath $Appliance.FullName `
                -Destination $Destination

            Write-Host "  [OK] Organized: $($Appliance.Name)" `
                -ForegroundColor Green
        }
    }

} else {

    Write-Host "  No OVA appliances found." -ForegroundColor Yellow
    Write-Host "  Checking for alternative VM file formats..."

    Get-ChildItem -LiteralPath $ExtractDir -Recurse -File |
        Where-Object {
            $_.Extension -in @(
                ".ovf", ".vmdk", ".vdi",
                ".vbox", ".vhd", ".vhdx", ".zip", ".7z"
            )
        } |
        Select-Object Name, FullName |
        Format-Table -AutoSize

    Write-Host "  Alternative files retained in Extracted-CTF." `
        -ForegroundColor Yellow
}

# Display final project structure
Write-Host "`n[5/5] Verifying project structure..." -ForegroundColor Cyan

Get-ChildItem -LiteralPath $Root |
    Select-Object Mode, Name, Length |
    Format-Table -AutoSize

Write-Host "`nVirtual machine appliances:" -ForegroundColor Cyan

$RootAppliances = @(
    Get-ChildItem -LiteralPath $Root -File -Filter "*.ova"
)

$RootAppliances |
    Select-Object Name, @{
        Name = "Size (GB)"
        Expression = {
            [math]::Round($_.Length / 1GB, 2)
        }
    } |
    Format-Table -AutoSize

if ($RootAppliances.Count -eq 2) {
    Write-Host "  [OK] Two OVA appliances detected." -ForegroundColor Green
} else {
    Write-Host "  [REVIEW] Expected two VM appliances. Found $($RootAppliances.Count)." `
        -ForegroundColor Yellow
}

Write-Host "`n============================================" -ForegroundColor Cyan
Write-Host " PROJECT ORGANIZATION COMPLETE" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Cyan

Write-Host "`nProject location:"
Write-Host $Root

# Open completed project directory
Invoke-Item -LiteralPath $Root
