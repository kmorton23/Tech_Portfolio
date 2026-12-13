# Configure browser access on Windows loopback, without an open SSH tunnel.
# Preview by default. -Apply configures the guest and gracefully reboots the VM.
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string]$GuestAddress,
    [string]$VmName = 'PLEX-MEDIA-01',
    [string]$GuestUser = 'mediaadmin',
    [ValidateRange(1,65535)] [int]$SshPort = 2222,
    [string]$SshIdentity = (Join-Path $HOME '.ssh\mortons-plex'),
    [string]$VBoxManagePath = (Join-Path ${env:ProgramFiles} 'Oracle\VirtualBox\VBoxManage.exe'),
    [switch]$PlexOnly,
    [switch]$Apply
)

$ErrorActionPreference = 'Stop'
$address = $null
if ($GuestAddress -notmatch '^\d{1,3}(\.\d{1,3}){3}$' -or
    -not [System.Net.IPAddress]::TryParse($GuestAddress,[ref]$address) -or
    $address.ToString() -ne $GuestAddress -or
    $GuestAddress -notmatch '^(10\.|172\.(1[6-9]|2\d|3[01])\.|192\.168\.)') {
    throw 'Supply the verified private IPv4 address of the intended VM.'
}
if ($GuestUser -notmatch '^[a-z_][a-z0-9_-]*$') { throw 'Invalid Ubuntu username.' }
if (!(Test-Path -LiteralPath $VBoxManagePath -PathType Leaf)) { throw 'VBoxManage not found.' }

function Get-MatrixVmInfo {
    $lines = & $VBoxManagePath showvminfo $VmName --machinereadable
    if ($LASTEXITCODE -ne 0) { throw "Unable to read settings of $VmName." }
    $lines
}

$info = @(Get-MatrixVmInfo)
if ($info -notcontains 'nic1="nat"' -or
    ($info | Where-Object { $_ -match '^nic(?:[2-9]|\d{2,})="(?!none"|null")[^"]+"' })) {
    throw 'Expected one per-VM NAT adapter and no other enabled adapters.'
}
$mode = 'plex'
$rules = @(
    [pscustomobject]@{ Name='PlexLocal'; HostPort=32401; GuestPort=32401; Url='http://127.0.0.1:32401/web' }
)
if (!$PlexOnly) {
    $mode = 'all'
    $rules += [pscustomobject]@{ Name='RadarrLocal'; HostPort=7878; GuestPort=17878; Url='http://127.0.0.1:7878/' }
    $rules += [pscustomobject]@{ Name='SonarrLocal'; HostPort=8989; GuestPort=18989; Url='http://127.0.0.1:8989/' }
}
$existing = foreach ($line in $info) {
    if ($line -match '^Forwarding\(\d+\)="([^"]+)"$') { $Matches[1] }
}
$sshRule = $existing | Where-Object {
    $f = $_ -split ','
    $f.Count -eq 6 -and $f[1] -eq 'tcp' -and $f[2] -eq '127.0.0.1' -and
        $f[3] -eq [string]$SshPort -and $f[5] -eq '22'
}
if (!$sshRule) { throw 'No existing loopback guest SSH rule matched the specified SSH port.' }

$pending = foreach ($rule in $rules) {
    $hostPort = [string]$rule.HostPort
    $expected = "$($rule.Name),tcp,127.0.0.1,$hostPort,$GuestAddress,$($rule.GuestPort)"
    if ($existing -contains $expected) { continue }
    foreach ($line in $existing) {
        $f = $line -split ','
        if ($f[0] -eq $rule.Name -or ($f[1] -eq 'tcp' -and $f[3] -eq $hostPort)) {
            throw "Conflicting VirtualBox rule: $line"
        }
    }
    if (Get-NetTCPConnection -State Listen -LocalPort $rule.HostPort -ErrorAction SilentlyContinue) {
        throw "Port $hostPort is already in use. Close any old app tunnel and retry."
    }
    $expected
}

Write-Host "Plan: $VmName, Windows loopback only, guest $GuestAddress, proxy mode $mode."
foreach ($rule in $rules) { Write-Host "  $($rule.Name): $($rule.Url)" }
if (!$Apply) { return }
if ($info -notcontains 'VMState="running"') { throw "Start $VmName first." }
if (!(Test-Path -LiteralPath $SshIdentity -PathType Leaf)) { throw 'SSH identity file not found.' }
$ssh = (Get-Command ssh.exe -CommandType Application).Source
$guestScript = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'guest\configure-local-access.sh') -Raw
$guestScript = $guestScript.Replace("`r`n", "`n") + "`n"
$payload = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($guestScript))
$remote = 'set -e; p=$(mktemp); trap ''rm -f "$p"'' EXIT; printf %s MATRIX_PAYLOAD | base64 -d > "$p"; sudo bash "$p" MATRIX_ADDRESS MATRIX_MODE; sudo shutdown -P +1'
$remote = $remote.Replace('MATRIX_PAYLOAD',$payload).Replace('MATRIX_ADDRESS',$GuestAddress).Replace('MATRIX_MODE',$mode)
& $ssh -t -o StrictHostKeyChecking=yes -o ConnectTimeout=10 -p $SshPort -i $SshIdentity "$GuestUser@127.0.0.1" $remote
if ($LASTEXITCODE -ne 0) { throw 'Guest setup did not finish; no new VirtualBox rules applied.' }

$deadline = (Get-Date).AddMinutes(3)
do {
    Start-Sleep -Seconds 3
    $off = (Get-MatrixVmInfo) -contains 'VMState="poweroff"'
} until ($off -or (Get-Date) -ge $deadline)
if (!$off) { throw 'Normal shutdown timed out. No new VirtualBox rules applied.' }
foreach ($rule in $pending) {
    & $VBoxManagePath modifyvm $VmName --natpf1 $rule
    if ($LASTEXITCODE -ne 0) { throw "Could not apply $rule. VM is off; inspect existing rules before retrying." }
}
& $VBoxManagePath startvm $VmName --type headless
if ($LASTEXITCODE -ne 0) { throw "Could not restart $VmName." }
Write-Host 'VM started. Close the old SSH tunnel and verify the printed URLs from Windows.'
