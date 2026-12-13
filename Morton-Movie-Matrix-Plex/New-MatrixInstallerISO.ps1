#requires -Version 5.1
function ConvertTo-MatrixXorrisoPath {
    param([Parameter(Mandatory)][string]$Path)
    $p = [IO.Path]::GetFullPath($Path)
    if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) { return $p }
    if ($p -notmatch '^([A-Za-z]):\\(.*)$') { throw "Use a drive-letter path, not a network path: $p" }
    '/' + $Matches[1].ToLowerInvariant() + '/' + $Matches[2].Replace('\','/')
}
function New-MatrixInstallerISO {
    param(
        [Parameter(Mandatory)][string]$Xorriso,
        [Parameter(Mandatory)][string]$Source,
        [Parameter(Mandatory)][string]$Stage,
        [Parameter(Mandatory)][string]$Destination
    )
    function Run-Xorriso([string[]]$XArgs) {
        & $Xorriso @XArgs
        if ($LASTEXITCODE -ne 0) { throw "xorriso failed: $($XArgs[0]) (exit $LASTEXITCODE)." }
    }
    if (Test-Path -LiteralPath $Destination) { throw 'Refusing to overwrite an installer ISO.' }
    $grub = Join-Path $Stage 'grub.cfg'
    $manifest = Join-Path $Stage 'md5sum.txt'
    $inputDrive = 'stdio:' + (ConvertTo-MatrixXorrisoPath $Source)
    $outputDrive = 'stdio:' + (ConvertTo-MatrixXorrisoPath $Destination)
    $g = ConvertTo-MatrixXorrisoPath $grub
    $m = ConvertTo-MatrixXorrisoPath $manifest
    Run-Xorriso @('-osirrox','on','-indev',$inputDrive,'-extract','/boot/grub/grub.cfg',$g,
                '-extract','/md5sum.txt',$m) | Out-Host
    foreach ($file in @($grub,$manifest)) { (Get-Item -LiteralPath $file).IsReadOnly = $false }
    $cfg = [IO.File]::ReadAllText($grub).Replace("`r`n","`n")
    $boot = '(?m)^([ \t]*linux[ \t]+/casper/vmlinuz\b[^\r\n]*?)[ \t]+---'
    if (-not [regex]::IsMatch($cfg,$boot)) { throw 'Expected Ubuntu GRUB entry not found; no VM was created.' }
    $cfg = [regex]::Replace($cfg,$boot,'${1} autoinstall ---')
    $cfg = [regex]::Replace($cfg,'(?m)^[ \t]*set[ \t]+timeout=[^\r\n]*\n','')
    $enc = New-Object System.Text.UTF8Encoding($false)
    [IO.File]::WriteAllText($grub,("set timeout=3`nset default=0`n" + $cfg),$enc)
    $md5 = (Get-FileHash -LiteralPath $grub -Algorithm MD5).Hash.ToLowerInvariant()
    $sumText = [IO.File]::ReadAllText($manifest)
    if ($sumText -notmatch '(?m)^[a-fA-F0-9]{32}[ \t]+') { throw 'Invalid base ISO checksum manifest.' }
    $line = '(?m)^[a-fA-F0-9]{32}([ \t]+\*?(?:\./)?boot/grub/grub\.cfg\r?)$'
    $sumText = [regex]::Replace($sumText,$line,($md5 + '${1}'))
    [IO.File]::WriteAllText($manifest,$sumText,$enc)
    $config = ConvertTo-MatrixXorrisoPath (Join-Path $Stage 'autoinstall.yaml')
    $payload = ConvertTo-MatrixXorrisoPath (Join-Path $Stage 'guest')
    Run-Xorriso @('-indev',$inputDrive,'-outdev',$outputDrive,
       '-map',$g,'/boot/grub/grub.cfg','-map',$m,'/md5sum.txt','-map',$config,'/autoinstall.yaml',
       '-map',$payload,'/mmm','-boot_image','any','replay') | Out-Host
    $report = @(Run-Xorriso @('-indev',$outputDrive,'-report_el_torito','plain',
        '-ls','/autoinstall.yaml','/mmm/install-stack.sh','--'))
    $report | Out-Host
    if (-not ($report -match 'BIOS\s+y') -or
        -not ($report -match '/autoinstall\.yaml') -or -not ($report -match '/mmm/install-stack\.sh')) {
        throw 'Prepared ISO failed the BIOS/payload check. No VM was created.'
    }
}
