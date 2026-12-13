#requires -Version 5.1
[CmdletBinding()]
param(
    [ValidatePattern('^[a-z][a-z0-9_]{1,20}$')][string]$GuestUser = 'mediaadmin',
    [ValidatePattern('^[a-z0-9][a-z0-9-]{0,62}$')][string]$ExpectedGuestHostname = 'plex-media-01',
    [ValidateRange(1024,65535)][int]$SshPort = 2222,
    [string]$SshIdentity = (Join-Path $HOME '.ssh\mortons-plex'),
    [switch]$Organizers,
    [switch]$Apply
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$identity = (Get-Item -LiteralPath $SshIdentity).FullName
$ssh = (Get-Command ssh.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
$scp = (Get-Command scp.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
$dest = "$GuestUser@127.0.0.1"
$opts = @('-i',$identity,'-o','IdentitiesOnly=yes','-o','HostKeyAlgorithms=ssh-ed25519',
          '-o','StrictHostKeyChecking=ask','-o','ConnectTimeout=10')
$sshOpts = @('-p',"$SshPort") + $opts
$guest = @(& $ssh @sshOpts $dest 'hostname -s; grep -x ID=ubuntu /etc/os-release; grep -x VERSION_CODENAME=noble /etc/os-release; dpkg --print-architecture')
if ($LASTEXITCODE -ne 0) { throw 'SSH failed. Verify the VM, key, correct user, and host fingerprint.' }
if ($guest.Count -ne 4 -or $guest[0] -cne $ExpectedGuestHostname -or $guest[1] -cne 'ID=ubuntu' -or $guest[2] -cne 'VERSION_CODENAME=noble' -or $guest[3] -cne 'amd64') {
    throw "Expected $ExpectedGuestHostname, Ubuntu Noble, amd64. No guest files were written."
}
if (-not $Apply) {
    Write-Host 'SSH and Ubuntu identity verified. Preview only; add -Apply to configure Docker and Plex.'
    return
}
$stage = @(& $ssh @sshOpts $dest 'umask 077; mktemp -d /tmp/mmm-install.XXXXXXXX')
if ($LASTEXITCODE -ne 0 -or $stage.Count -ne 1 -or $stage[0] -notmatch '^/tmp/mmm-install\.[A-Za-z0-9]{8}$') {
    throw 'Could not create a private guest staging directory.'
}
$stage = $stage[0]
$payload = @('compose.yaml','bootstrap-guest.sh','install-stack.sh' | ForEach-Object { Join-Path (Join-Path $PSScriptRoot 'guest') $_ })
$scpOpts = @('-P',"$SshPort") + $opts
& $scp @scpOpts @payload "${dest}:${stage}/"
if ($LASTEXITCODE -ne 0) { throw 'SCP failed. No provisioning command was launched.' }
$profile = if ($Organizers) { 'organizers' } else { 'up' }
$remote = "sudo install -d -m 0755 /opt/morton-movie-matrix && sudo install -m 0644 $stage/compose.yaml $stage/bootstrap-guest.sh $stage/install-stack.sh /opt/morton-movie-matrix/ && sudo /bin/bash /opt/morton-movie-matrix/install-stack.sh $GuestUser $profile"
& $ssh '-t' @sshOpts $dest $remote
if ($LASTEXITCODE -ne 0) { throw 'Guest setup reported an error. Review /var/log/morton-movie-matrix.log on the VM.' }
Write-Host 'Guest provisioning returned success. Verify Plex in the SSH tunnel and complete account setup.'
