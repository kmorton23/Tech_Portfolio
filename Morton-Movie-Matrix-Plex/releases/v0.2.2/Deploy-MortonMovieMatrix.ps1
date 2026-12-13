#requires -Version 5.1
[CmdletBinding(DefaultParameterSetName='ISO')]
param(
    [Parameter(Mandatory,ParameterSetName='ISO')][string]$IsoPath,
    [Parameter(Mandatory,ParameterSetName='OVA')][string]$OvaPath,
    [Parameter(ParameterSetName='ISO')][string]$SshPublicKeyPath = (Join-Path $HOME '.ssh\id_ed25519.pub'),
    [Parameter(ParameterSetName='ISO')][string]$XorrisoPath,
    [Parameter(ParameterSetName='ISO')][ValidatePattern('^[a-z][a-z0-9_]{1,20}$')][string]$GuestUser = 'mediaadmin',
    [Parameter(ParameterSetName='ISO')][string]$ExportOvaPath,
    [Parameter(ParameterSetName='ISO')][switch]$Organizers,
    [Parameter(ParameterSetName='OVA')][ValidatePattern('^[A-Fa-f0-9]{64}$')][string]$ExpectedOvaSha256,
    [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9_-]{0,62}$')][string]$VmName = 'PLEX-MEDIA-01',
    [ValidatePattern('^10\.(?:0|[1-9][0-9]?|1[0-9]{2}|2[0-4][0-9]|25[0-5])\.(?:0|[1-9][0-9]?|1[0-9]{2}|2[0-4][0-9]|25[0-5])\.0/24$')][string]$NatSubnet = '10.78.30.0/24',
    [ValidateRange(1024,65535)][int]$SshPort = 2222,
    [ValidateRange(1,32)][int]$Cpus = 4,
    [ValidateRange(2048,65536)][int]$RamMB = 8192,
    [Parameter(ParameterSetName='ISO')][ValidateRange(32,512)][int]$DiskGB = 40,
    [string]$BaseFolder = (Join-Path $HOME 'VirtualBox VMs'),
    [ValidateRange(5,180)][int]$TimeoutMinutes = 45,
    [switch]$Apply
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$base = [IO.Path]::GetFullPath($BaseFolder)
function Assert-LocalStorage([string]$Path) {
    if ($Path -notmatch '^[a-zA-Z]:\\' -or $Path -match '(?i)[\\/]OneDrive(?:[\\ /]|$)') {
        throw "Choose a local Windows drive outside OneDrive: $Path"
    }
    foreach ($sync in @($env:OneDrive, $env:OneDriveConsumer, $env:OneDriveCommercial)) {
        if ($sync -and ($Path+'\').StartsWith(($sync.TrimEnd('\')+'\'),[StringComparison]::OrdinalIgnoreCase)) {
            throw "Choose an unsynced folder: $Path"
        }
    }
}
Assert-LocalStorage $base

function Find-Application([string]$Name) {
    $app = Get-Command $Name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($app) { return $app.Source }
    if ($Name -eq 'VBoxManage.exe' -and $env:ProgramFiles) {
        $p = Join-Path $env:ProgramFiles 'Oracle\VirtualBox\VBoxManage.exe'
        if (Test-Path -LiteralPath $p -PathType Leaf) { return $p }
    }
    throw "Required application not found: $Name"
}
$vbox = Find-Application 'VBoxManage.exe'
function V([string[]]$A) {
    $output = & $vbox @A
    if ($LASTEXITCODE -ne 0) { throw "VBoxManage $($A[0]) failed with exit code $LASTEXITCODE." }
    $output
}
function VBox-Do([string[]]$A) { V $A | Out-Host }
$v = @(V @('--version')) -join ''
if ($v -notmatch '^7\.[12]\.') { throw "Use VirtualBox 7.1 or 7.2; found $v." }

function IPv4Number([string]$Ip) {
    $b = ([Net.IPAddress]::Parse($Ip)).GetAddressBytes()
    return ([uint64]$b[0]*16777216 + [uint64]$b[1]*65536 + [uint64]$b[2]*256 + $b[3])
}
$lo = IPv4Number ($NatSubnet.Split('/')[0]); $hi = $lo + 255
foreach ($route in @(Get-NetRoute -AddressFamily IPv4)) {
    $s = $route.DestinationPrefix.Split('/')
    $bits = [int]$s[1]
    if ($bits -eq 0) { continue }
    $size = [uint64][Math]::Pow(2,32-$bits)
    $a = [uint64]([Math]::Floor((IPv4Number $s[0]) / $size) * $size)
    if ($lo -le ($a+$size-1) -and $hi -ge $a) {
        throw "$NatSubnet overlaps Windows route $($route.DestinationPrefix). Use -NatSubnet with an unused 10.x.y.0/24."
    }
}
# Loopback forwarding changes Windows access, not your LAN/router or other VMs.
Write-Host "Plan: $VmName, $Cpus vCPU, $RamMB MB, private NAT $NatSubnet, host-only SSH 127.0.0.1:${SshPort}."
if ($PSCmdlet.ParameterSetName -eq 'OVA') {
    $opts = @{OvaPath=$OvaPath; VmName=$VmName; BaseFolder=$base; Cpus=$Cpus; RamMB=$RamMB;
              NatSubnet=$NatSubnet; SshPort=$SshPort}
    if ($ExpectedOvaSha256) { $opts.ExpectedSha256=$ExpectedOvaSha256 }
    if ($Apply) { $opts.Apply=$true; $opts.Start=$true }
    & (Join-Path $PSScriptRoot 'Import-MatrixOVA.ps1') @opts
    if ($Apply) { Write-Host 'Imported appliance boot requested. Confirm guest provisioning and Plex before use.' }
    return
}

$iso = (Get-Item -LiteralPath $IsoPath).FullName
$expectedIso = 'e907d92eeec9df64163a7e454cbc8d7755e8ddc7ed42f99dbc80c40f1a138433'
if ((Get-FileHash -LiteralPath $iso -Algorithm SHA256).Hash -ine $expectedIso) {
    throw 'This installer path requires the verified Ubuntu 24.04.4 amd64 server ISO. Hash mismatch.'
}
Write-Host "Ubuntu installer SHA-256 verified: $expectedIso"
if ($GuestUser -in @('root','admin','ubuntu','nobody')) { throw 'Use a dedicated non-system username, such as mediaadmin.' }
$key = (Get-Content -LiteralPath $SshPublicKeyPath -Raw).Trim()
if ($key -notmatch '^(ssh-ed25519 [A-Za-z0-9+/]+=*)(?:[ \t]+[^\r\n]+)?$') {
    throw 'Provide one OpenSSH Ed25519 public key (.pub). Never provide a private key.'
}
$key = $Matches[1]
$exportPath = $null
if ($ExportOvaPath) {
    $exportPath = [IO.Path]::GetFullPath($ExportOvaPath)
    Assert-LocalStorage $exportPath
    if ([IO.Path]::GetExtension($exportPath) -ine '.ova' -or (Test-Path -LiteralPath $exportPath)) {
        throw 'Export must be a new .ova path.'
    }
    if (-not (Test-Path -LiteralPath (Split-Path -Parent $exportPath) -PathType Container)) {
        throw 'Create the export parent folder before deployment.'
    }
}
if (@(V @('list','vms')) -match ('^"' + [regex]::Escape($VmName) + '"\s+\{')) {
    throw "VM '$VmName' exists; inspect it or choose a new name. Nothing was changed."
}
$vmDir = Join-Path $base $VmName
if (Test-Path -LiteralPath $vmDir) { throw "Target directory already exists: $vmDir" }
$listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,$SshPort)
try { $listener.Start() } catch { throw "Port $SshPort is already occupied; use -SshPort." } finally { $listener.Stop() }
if ($XorrisoPath) {
    $xorriso = (Get-Item -LiteralPath $XorrisoPath).FullName
} else {
    $app = Get-Command xorriso.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($app) { $xorriso = $app.Source }
    elseif (Test-Path -LiteralPath 'C:\msys64\usr\bin\xorriso.exe' -PathType Leaf) { $xorriso = 'C:\msys64\usr\bin\xorriso.exe' }
    else { throw 'Install Windows xorriso from MSYS2 or pass its exact -XorrisoPath. No WSL is needed.' }
}
& $xorriso '-version' | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Windows xorriso could not start; verify its path and dependencies.' }
if ($exportPath) { Write-Host "Will export clean Ubuntu checkpoint before application setup: $exportPath" }
if (-not $Apply) { Write-Host 'Preview passed. Add -Apply to create and boot only this new VM.'; return }

$stage = Join-Path $base ('.mmm-stage-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path (Join-Path $stage 'guest') -Force | Out-Null
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Put-Lf([string]$Path,[string]$Value) { [IO.File]::WriteAllText($Path,($Value -replace "`r`n","`n"),$utf8) }
foreach ($f in @('compose.yaml','bootstrap-guest.sh','install-stack.sh')) {
    Put-Lf (Join-Path (Join-Path $stage 'guest') $f) (Get-Content -LiteralPath (Join-Path (Join-Path $PSScriptRoot 'guest') $f) -Raw)
}
$profile = if ($Organizers) { 'organizers' } else { 'up' }
$service = @"
[Unit]
Description=Morton Movie Matrix initial Plex setup
Wants=network-online.target
After=network-online.target cloud-final.service
[Service]
Type=oneshot
ExecStart=/bin/bash /opt/morton-movie-matrix/install-stack.sh $GuestUser $profile
TimeoutStartSec=45min
[Install]
WantedBy=multi-user.target
"@
Put-Lf (Join-Path $stage 'guest\morton-movie-matrix.service') ($service + "`n")
$yaml = @"
autoinstall:
  version: 1
  refresh-installer:
    update: false
  locale: en_US.UTF-8
  keyboard:
    layout: us
  identity:
    hostname: plex-media-01
    username: $GuestUser
    password: '!'
  ssh:
    install-server: true
    allow-pw: false
    authorized-keys:
      - '$key'
  storage:
    layout:
      name: direct
      match:
        size: largest
  updates: security
  shutdown: poweroff
  late-commands:
    - install -d -m 0755 /target/opt/morton-movie-matrix
    - cp /cdrom/mmm/compose.yaml /cdrom/mmm/bootstrap-guest.sh /cdrom/mmm/install-stack.sh /target/opt/morton-movie-matrix/
    - install -m 0644 /cdrom/mmm/morton-movie-matrix.service /target/etc/systemd/system/morton-movie-matrix.service
    - 'printf "%s ALL=(ALL) NOPASSWD: ALL\n" "$GuestUser" > /target/etc/sudoers.d/90-matrix-admin'
    - chmod 0440 /target/etc/sudoers.d/90-matrix-admin
    - curtin in-target --target=/target -- visudo -c
    - curtin in-target --target=/target -- systemctl enable morton-movie-matrix.service
    - 'printf "MMM:OS_INSTALLED\n" >/dev/ttyS0'
"@
Put-Lf (Join-Path $stage 'autoinstall.yaml') ($yaml + "`n")
$custom = Join-Path $stage 'matrix-autoinstall.iso'
Write-Host "Staging and diagnostics: $stage"
. (Join-Path $PSScriptRoot 'New-MatrixInstallerISO.ps1')
New-MatrixInstallerISO -Xorriso $xorriso -Source $iso -Stage $stage -Destination $custom
Write-Host 'Installer remaster completed. Registering the new VM.'
VBox-Do @('createvm','--name',$VmName,'--ostype','Ubuntu_64','--basefolder',$base,'--register')
$disk = Join-Path $vmDir 'system.vdi'
$serial = Join-Path $stage 'guest-serial.log'
VBox-Do @('createmedium','disk','--filename',$disk,'--size',([string]($DiskGB*1024)),'--format','VDI')
VBox-Do @('storagectl',$VmName,'--name','SATA','--add','sata','--controller','IntelAhci','--portcount','2','--bootable','on')
VBox-Do @('storageattach',$VmName,'--storagectl','SATA','--port','0','--device','0','--type','hdd','--medium',$disk)
VBox-Do @('storageattach',$VmName,'--storagectl','SATA','--port','1','--device','0','--type','dvddrive','--medium',$custom)
VBox-Do @('modifyvm',$VmName,'--cpus',"$Cpus",'--memory',"$RamMB",'--firmware','bios',
    '--boot1','dvd','--boot2','disk','--boot3','none','--boot4','none',
    '--nic1','nat','--nat-net1',$NatSubnet,'--nat-localhostreachable1','off',
    '--nat-pf1',"matrix-ssh,tcp,127.0.0.1,$SshPort,,22",'--cable-connected1','on',
    '--uart1','0x3F8','4','--uart-mode1','file',$serial)
$info = @(V @('showvminfo',$VmName,'--machinereadable'))
$fw = @($info | Where-Object { $_ -match '^Forwarding\(\d+\)=' })
if ($fw.Count -ne 1 -or $fw[0] -notmatch [regex]::Escape("matrix-ssh,tcp,127.0.0.1,$SshPort,,22") -or
    $info -notcontains 'nic1="nat"') { throw 'NAT/SSH settings did not verify. The installer was not started.' }
VBox-Do @('startvm',$VmName,'--type','headless')
Write-Host 'Installing Ubuntu. Waiting for the installer to power the VM off.'
function Has-Marker([string]$File,[string]$Marker) {
    if (-not (Test-Path -LiteralPath $File)) { return $false }
    try {
        $f = [IO.File]::Open($File,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
        try {
            $reader = New-Object IO.StreamReader($f)
            try { return $reader.ReadToEnd().Contains($Marker) }
            finally { $reader.Dispose() }
        } finally { $f.Dispose() }
    } catch [IO.IOException] { return $false }
}
$deadline = (Get-Date).AddMinutes($TimeoutMinutes)
do {
    Start-Sleep -Seconds 8
    $i = @(V @('showvminfo',$VmName,'--machinereadable'))
    if ($i -contains 'VMState="aborted"') { throw 'Ubuntu VM aborted. Open VirtualBox Manager to inspect it.' }
    if ($i -contains 'VMState="poweroff"') { break }
} while ((Get-Date) -lt $deadline)
if ($i -notcontains 'VMState="poweroff"' -or -not (Has-Marker $serial 'MMM:OS_INSTALLED')) {
    throw "Ubuntu installation was not verified. Inspect the VM console and $serial. Nothing was deleted."
}
VBox-Do @('storageattach',$VmName,'--storagectl','SATA','--port','1','--device','0','--type','dvddrive','--medium','none')
VBox-Do @('modifyvm',$VmName,'--boot1','disk','--boot2','none','--uart-mode1','disconnected')
if ($exportPath) {
    VBox-Do @('modifyvm',$VmName,'--nat-pf1','delete','matrix-ssh')
    try {
        VBox-Do @('export',$VmName,'--output',$exportPath,'--options','manifest,nomacs')
    } finally {
        VBox-Do @('modifyvm',$VmName,'--nat-pf1',"matrix-ssh,tcp,127.0.0.1,$SshPort,,22")
    }
    Write-Host ('Private base OVA SHA-256: ' + (Get-FileHash -LiteralPath $exportPath -Algorithm SHA256).Hash)
}
VBox-Do @('snapshot',$VmName,'take','00-ubuntu-before-plex','--description','Clean Ubuntu, before Docker and Plex setup')
$stackLog = Join-Path $stage 'stack-serial.log'
VBox-Do @('modifyvm',$VmName,'--uart-mode1','file',$stackLog)
VBox-Do @('startvm',$VmName,'--type','headless')
Write-Host 'Ubuntu installed. Installing Docker and starting Plex inside the guest.'
$deadline = (Get-Date).AddMinutes($TimeoutMinutes)
do {
    Start-Sleep -Seconds 5
    if (Has-Marker $stackLog 'MMM:STACK_FAILED') { throw "Guest setup failed. Open the guest console or SSH to review /var/log/morton-movie-matrix.log." }
    if (Has-Marker $stackLog 'MMM:STACK_READY') { break }
} while ((Get-Date) -lt $deadline)
if (-not (Has-Marker $stackLog 'MMM:STACK_READY')) { throw "Plex readiness not confirmed. VM left running; check $stackLog." }
Write-Host 'Plex answered its local health check. Your account and playback have not been verified.'
Write-Host "Compare the SSH host-key fingerprint with: $stackLog"
Write-Host "Open the Windows tunnel: ssh -N -o ExitOnForwardFailure=yes -p $SshPort -L 127.0.0.1:32400:127.0.0.1:32400 $GuestUser@127.0.0.1"
Write-Host 'Then open http://127.0.0.1:32400/web and follow the claim steps in README.md.'
