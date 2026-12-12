#requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$OvaPath,
    [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9_-]{0,62}$')][string]$VmName = 'PLEX-MEDIA-01',
    [string]$BaseFolder = (Join-Path $HOME 'VirtualBox VMs'),
    [ValidateRange(1,32)][int]$Cpus = 4,
    [ValidateRange(2048,65536)][int]$RamMB = 8192,
    [ValidateRange(1024,65535)][int]$SshPort = 2222,
    [ValidatePattern('^[A-Fa-f0-9]{64}$')][string]$ExpectedSha256,
    [switch]$Apply,
    [switch]$Start
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if ($Start -and -not $Apply) { throw 'Use -Apply with -Start.' }
if (-not (Test-Path -LiteralPath $OvaPath -PathType Leaf)) { throw "OVA not found: $OvaPath" }
$ova = (Get-Item -LiteralPath $OvaPath).FullName
if ([IO.Path]::GetExtension($ova) -ine '.ova') { throw 'Pass a .ova appliance, not an ISO or VDI.' }
$base = [IO.Path]::GetFullPath($BaseFolder)
$vbox = $null
$onPath = Get-Command VBoxManage.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if ($onPath) { $vbox = $onPath.Source }
if (-not $vbox) { $vbox = Join-Path $env:ProgramFiles 'Oracle\VirtualBox\VBoxManage.exe' }
if (-not (Test-Path -LiteralPath $vbox -PathType Leaf)) { throw 'Install VirtualBox 7.x or put VBoxManage.exe on PATH.' }
$tar = (Get-Command tar.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source

function Invoke-VBox([string[]]$ArgList) {
    $lines = & $vbox @ArgList
    if ($LASTEXITCODE -ne 0) { throw "VBoxManage $($ArgList -join ' ') failed (exit $LASTEXITCODE)." }
    $lines
}
$version = Invoke-VBox @('--version')
if ($version -notmatch '^7\.(\d+)') { throw "This starter targets VirtualBox 7.x; found $version." }
$modernCli = [int]$Matches[1] -ge 1
$cableFlag = if ($modernCli) { '--cable-connected1' } else { '--cableconnected1' }
$natFlag = if ($modernCli) { '--nat-pf1' } else { '--natpf1' }
$hash = (Get-FileHash -LiteralPath $ova -Algorithm SHA256).Hash
if ($ExpectedSha256 -and $ExpectedSha256 -ine $hash) { throw 'OVA SHA-256 does not match.' }
Write-Host "Appliance SHA-256: $hash"

# Only read the manifest from the archive. Refuse multi-VM appliances.
$archiveEntries = & $tar -tf $ova
if ($LASTEXITCODE -ne 0) { throw 'Cannot list the OVA archive.' }
$ovf = @($archiveEntries | Where-Object { $_ -match '(?i)\.ovf$' })
if ($ovf.Count -ne 1 -or $ovf[0].StartsWith('-')) { throw 'Expected exactly one OVF descriptor.' }
$descriptor = & $tar -xOf $ova -- $ovf[0]
if ($LASTEXITCODE -ne 0) { throw 'Cannot read the OVF descriptor.' }
$xmlSettings = New-Object System.Xml.XmlReaderSettings
$xmlSettings.DtdProcessing = [System.Xml.DtdProcessing]::Prohibit
$xmlSettings.XmlResolver = $null
$source = New-Object System.IO.StringReader -ArgumentList ($descriptor -join "`n")
$reader = [System.Xml.XmlReader]::Create($source,$xmlSettings)
try {
    $doc = New-Object System.Xml.XmlDocument
    $doc.XmlResolver = $null
    $doc.Load($reader)
    $systems = $doc.GetElementsByTagName('VirtualSystem','http://schemas.dmtf.org/ovf/envelope/1')
    if ($systems.Count -ne 1) { throw 'Expected a single-VM OVF appliance.' }
} finally { $reader.Dispose(); $source.Dispose() }

$registered = @(Invoke-VBox @('list','vms'))
if ($registered -match ('^"' + [regex]::Escape($VmName) + '"\s+\{')) {
    throw "VM '$VmName' already exists. Nothing was changed. Use a new name or inspect the existing VM."
}
if (Test-Path -LiteralPath (Join-Path $base $VmName)) { throw 'The target VM directory already exists.' }
$socket = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,$SshPort)
try { $socket.Start() } catch { throw "Host loopback port $SshPort is busy; use -SshPort." } finally { $socket.Stop() }

Write-Host "Plan: $VmName, $Cpus vCPU, $RamMB MB, NAT, loopback SSH $SshPort, pre-boot snapshot."
Invoke-VBox @('import',$ova,'--dry-run') | Out-Host
if (-not $Apply) { Write-Host 'Preview only. Add -Apply to import.'; return }
New-Item -ItemType Directory -Path $base -Force | Out-Null
try {
    Invoke-VBox @('import',$ova,'--options=importtovdi','--vsys','0','--vmname',$VmName,
        '--basefolder',$base,'--cpus',"$Cpus",'--memory',"$RamMB") | Out-Host
    $nicArgs = @('modifyvm',$VmName,'--nic1','nat',$cableFlag,'on')
    foreach ($n in 2..8) { $nicArgs += @("--nic$n",'none') }
    Invoke-VBox $nicArgs | Out-Host
    $info = @(Invoke-VBox @('showvminfo',$VmName,'--machinereadable'))
    # An appliance with inherited forwarding or a host folder share needs manual review.
    if ($info -match '^(?:Forwarding\(\d+\)|SharedFolderNameMachineMapping\d+)=') {
        throw 'Imported appliance has port forwards or shared folders. Inspect while powered off; the wrapper did not add SSH or start the VM.'
    }
    Invoke-VBox @('modifyvm',$VmName,$natFlag,"plex-ssh,tcp,127.0.0.1,$SshPort,,22") | Out-Host
    $info = @(Invoke-VBox @('showvminfo',$VmName,'--machinereadable'))
    $pf = @($info | Where-Object { $_ -match '^Forwarding\(\d+\)=' })
    if ($pf.Count -ne 1 -or $pf[0] -notmatch [regex]::Escape("plex-ssh,tcp,127.0.0.1,$SshPort,,22") -or
        $info -notcontains 'nic1="nat"') { throw 'Unexpected network configuration. VM was not started.' }
    foreach ($n in 2..8) {
        if ($info -match ('^nic'+$n+'=') -and $info -notcontains ('nic'+$n+'="none"')) { throw "NIC $n is not disabled." }
    }
    Invoke-VBox @('snapshot',$VmName,'take','00-imported-before-first-boot',
        '--description','NAT and loopback SSH only; before guest configuration') | Out-Host
    if ($Start) { Invoke-VBox @('startvm',$VmName,'--type','headless') | Out-Host }
    Write-Host "Imported '$VmName'. Guest setup and Plex playback still need verification."
} catch {
    Write-Warning "Deployment stopped: $($_.Exception.Message)"
    Write-Warning 'Check the VM in VirtualBox Manager. The wrapper never deletes or force-powers off a VM.'
    throw
}