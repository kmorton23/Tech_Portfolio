# ============================================================
# QUICKSTART CYBERSECURITY
# Career Simulation 3 - Capture The Flag
# All-in-One VirtualBox Deployment
# Version: 3.3
# ============================================================

# Portfolio adaptation of v3.0: replace the personal path with a required parameter.
# The deployment logic is otherwise unchanged. Review the shutdown allowlist.
param(
    [Parameter(Mandatory = $true)]
    [string]$Root,
    [switch]$ConfirmUnbootedImports
)

$ErrorActionPreference = "Stop"

# ============================================================
# CONFIGURATION
# ============================================================


$Evidence = Join-Path $Root "01-VM-Deployment"
$VMStorage = Join-Path $env:USERPROFILE "VirtualBox VMs"

$NetworkName = "Quickstart"
$Subnet = "10.0.2.0/24"
$SnapshotName = "CS3-Clean-Baseline"

$MinimumFreeGB = 100
$ShutdownTimeout = 180
$GuestRecoveryTimeout = 30
# Opt-in hard power-off of legacy course VMs only; may lose unsaved data.
$AllowLegacyHardPowerOff = $false
$AutoShutdown = $true
$StartVMs = $false # Start manually after disconnecting host from internet

$Machines = @(
    @{
        Name = "CS3-Kali-CTF"
        OVA = "Kali CTF.ova"
    },
    @{
        Name = "CS3-Windows-CTF"
        OVA = "Windows CTF.ova"
    }
)

# Existing Career Simulation machines.
# Endpoints first, infrastructure last.
# Wazuh and unrelated VMs are excluded.

$ShutdownOrder = @(
    "Kali-Trusted CS",
    "Kali-Untrusted CS",
    "CEO Workstation",
    "Production Server",
    "Webserver",
    "DNS Server CS",
    "Router-Firewall",
    "CS3-Kali-CTF",
    "CS3-Windows-CTF"
)

# ============================================================
# INITIALIZATION
# ============================================================

$script:CurrentStep = "Initialization"
$script:LastCompleted = "None"
$script:LastCommand = "None"
$script:LastExitCode = $null

$TranscriptStarted = $false
$DeploymentSucceeded = $false

$Timestamp = Get-Date -Format "yyyyMMdd-HHmmss"

if (!(Test-Path -LiteralPath $Root -PathType Container)) {
    throw "Project root not found: $Root"
}

New-Item -ItemType Directory -Path $Evidence -Force |
    Out-Null

$LogFile = Join-Path $Evidence "CS3-Deployment-$Timestamp.log"

$TranscriptFile = Join-Path $Evidence `
    "CS3-Transcript-$Timestamp.txt"

$ErrorFile = Join-Path $Evidence `
    "CS3-ERROR-$Timestamp.txt"

$CheckpointFile = Join-Path $Evidence `
    "CS3-Checkpoint-$Timestamp.txt"

$ShutdownReport = Join-Path $Evidence `
    "CS3-Shutdown-$Timestamp.txt"

# ============================================================
# LOGGING FUNCTIONS
# ============================================================

function Write-Log {
    param(
        [string]$Message,
        [string]$Level = "INFO"
    )

    $Time = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $Entry = "[$Time] [$Level] $Message"

    Add-Content -LiteralPath $LogFile -Value $Entry

    switch ($Level) {
        "OK" {
            Write-Host $Entry -ForegroundColor Green
        }
        "ERROR" {
            Write-Host $Entry -ForegroundColor Red
        }
        "WARN" {
            Write-Host $Entry -ForegroundColor Yellow
        }
        "STEP" {
            Write-Host "`n$Entry" -ForegroundColor Cyan
        }
        default {
            Write-Host $Entry
        }
    }
}

function Start-Step {
    param([string]$Name)

    $script:CurrentStep = $Name
    $script:LastCommand = "None"
    $script:LastExitCode = $null

    Write-Log $Name "STEP"
}

function Complete-Step {

    $script:LastCompleted = $script:CurrentStep

    @(
        "Timestamp: $(Get-Date)"
        "Current step: $script:CurrentStep"
        "Last completed: $script:LastCompleted"
        "Last command: $script:LastCommand"
        "Exit code: $script:LastExitCode"
    ) | Set-Content -LiteralPath $CheckpointFile

    Write-Log "Completed: $script:CurrentStep" "OK"
}

# ============================================================
# VIRTUALBOX COMMAND WRAPPER
# ============================================================

function Invoke-VBox {
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Arguments
    )

    $Quoted = (
        $Arguments | ForEach-Object {
            '"{0}"' -f $_
        }
    ) -join " "

    $script:LastCommand = "VBoxManage $Quoted"
    $script:LastExitCode = $null

    Write-Log "Executing: $script:LastCommand"

    $OldPreference = $ErrorActionPreference

    try {
        $ErrorActionPreference = "Continue"

        $Output = @(
            & $script:VBox @Arguments 2>&1 |
                ForEach-Object { $_.ToString() }
        )

        $ExitCode = $LASTEXITCODE
        $script:LastExitCode = $ExitCode
    }
    finally {
        $ErrorActionPreference = $OldPreference
    }

    foreach ($Line in $Output) {
        Add-Content -LiteralPath $LogFile -Value $Line
        Write-Host $Line -ForegroundColor DarkGray
    }

    # VirtualBox 7.2.6 returns 1 for an empty snapshot list.
    if ($ExitCode -eq 1 -and $Arguments.Count -ge 3 -and
        $Arguments[0] -eq "snapshot" -and $Arguments[2] -eq "list" -and
        ($Output -join "`n").Trim() -eq "This machine does not have any snapshots") {
        Write-Log "Empty snapshot list (expected for new VM)." "OK"
        return
    }

    if ($ExitCode -ne 0) {
        throw @"
VirtualBox command failed.
Command: $script:LastCommand
Native exit code: $ExitCode
Output:
$($Output -join "`n")
"@
    }

    return $Output
}

function Get-VMNames {
    param([switch]$Running)

    $ListType = "vms"

    if ($Running) {
        $ListType = "runningvms"
    }

    $Lines = @(
        Invoke-VBox -Arguments @("list", $ListType)
    )

    foreach ($Line in $Lines) {
        if ($Line -match '^"(.+)"\s+\{') {
            $Matches[1]
        }
    }
}

function Get-VMInfo {
    param([string]$Name)

    $Lines = @(
        Invoke-VBox -Arguments @(
            "showvminfo",
            $Name,
            "--machinereadable"
        )
    )

    $Info = @{}

    foreach ($Line in $Lines) {
        if ($Line -match '^([^=]+)=(.*)$') {
            $Info[$Matches[1].Trim('"')] =
                $Matches[2].Trim('"')
        }
    }

    return $Info
}

# ============================================================
# GRACEFUL SHUTDOWN FUNCTION
# ============================================================

function Stop-VMGracefully {
    param(
        [string]$Name,
        [int]$Timeout = 180
    )

    $Info = Get-VMInfo -Name $Name
    $State = $Info["VMState"]

    if ($State -eq "poweroff") {
        Write-Log "$Name already powered off." "OK"
        return
    }

    if ($State -ne "running") {
        throw "$Name is in state '$State'. Manual review required."
    }

    Write-Log "Requesting graceful ACPI shutdown: $Name"

    Add-Content -LiteralPath $ShutdownReport `
        -Value "$(Get-Date): Shutdown requested for $Name"

    Invoke-VBox -Arguments @(
        "controlvm",
        $Name,
        "acpipowerbutton"
    ) | Out-Null

    $Timer = [System.Diagnostics.Stopwatch]::StartNew()

    do {
        Start-Sleep -Seconds 5

        $Info = Get-VMInfo -Name $Name
        $State = $Info["VMState"]

        Write-Host (
            "Waiting for {0} | State: {1} | Elapsed: {2}s" -f
            $Name,
            $State,
            [int]$Timer.Elapsed.TotalSeconds
        ) -ForegroundColor Yellow

        if ($State -eq "poweroff") {

            $Timer.Stop()

            Write-Log "$Name shut down successfully." "OK"

            Add-Content -LiteralPath $ShutdownReport `
                -Value "$(Get-Date): $Name powered off successfully."

            return
        }

    } while ($Timer.Elapsed.TotalSeconds -lt $Timeout)

    $Timer.Stop()
    Write-Log "ACPI timeout for $Name. Shut down this guest using its own OS now; deployment will poll for $GuestRecoveryTimeout seconds." "WARN"
    Add-Content -LiteralPath $ShutdownReport -Value "$(Get-Date): ACPI timeout; guest shutdown recovery window opened for $Name"
    $Recovery = [System.Diagnostics.Stopwatch]::StartNew()
    do {
        $Info = Get-VMInfo -Name $Name
        $State = $Info["VMState"]
        if ($State -eq "poweroff") {
            Write-Log "$Name powered off during guest shutdown recovery." "OK"
            Add-Content -LiteralPath $ShutdownReport -Value "$(Get-Date): Guest shutdown verified for $Name"
            return
        }
        if ($State -notin @("running", "stopping")) {
            throw "Unexpected recovery state for ${Name}: $State. Manual review required."
        }
        Start-Sleep -Seconds 5
    } while ($Recovery.Elapsed.TotalSeconds -lt $GuestRecoveryTimeout)
    $State = (Get-VMInfo -Name $Name)["VMState"]
    if ($State -eq "poweroff") {
        Write-Log "$Name powered off at recovery deadline." "OK"
        Add-Content -LiteralPath $ShutdownReport -Value "$(Get-Date): Guest shutdown verified for $Name"
        return
    }
    # Save state by default for legacy guests; never force or save a CS3 guest
    # that must be powered off for configuration.
    if ($Name -notin $Machines.Name -and $Name -in $ShutdownOrder -and $State -eq "running") {
        if ($AllowLegacyHardPowerOff) {
            Write-Log "Explicitly enabled hard power-off for $Name; unsaved guest data may be lost." "WARN"
            Invoke-VBox -Arguments @("controlvm", $Name, "poweroff") | Out-Null
            $ExpectedState = "poweroff"
        } else {
            Write-Log "Saving state of legacy guest $Name after ACPI timeout." "WARN"
            Invoke-VBox -Arguments @("controlvm", $Name, "savestate") | Out-Null
            $ExpectedState = "saved"
        }
        $State = (Get-VMInfo -Name $Name)["VMState"]
        if ($State -ne $ExpectedState) { throw "Fallback failed for ${Name}: $State" }
        Add-Content -LiteralPath $ShutdownReport -Value "$(Get-Date): Fallback verified for ${Name}: $State"
        return
    }
    Add-Content -LiteralPath $ShutdownReport -Value "$(Get-Date): RECOVERY TIMEOUT - $Name"

    throw @"
Graceful shutdown timed out.
Virtual machine: $Name
Last detected state: $State
ACPI timeout: $Timeout seconds
Guest recovery timeout: $GuestRecoveryTimeout seconds

The guest may require manual shutdown.
No additional forced power-off was performed for this guest.
"@
}

# ============================================================
# NAT NETWORK VERIFICATION
# ============================================================

function Confirm-LabNetwork {

    $Output = @(
        Invoke-VBox -Arguments @(
            "list", "natnetworks"
        )
    )

    $Text = $Output -join "`n"

    $Blocks = $Text -split `
        '(?im)(?=^[ \t]*(?:NetworkName|Name):[ \t]*\S)'

    $Pattern = (
        '(?im)^[ \t]*(?:NetworkName|Name):[ \t]*' +
        [regex]::Escape($NetworkName) +
        '[ \t]*$'
    )

    $Network = @(
        $Blocks | Where-Object {
            $_ -match $Pattern
        }
    )

    if ($Network.Count -eq 0) {
        return $false
    }

    $NetworkText = $Network -join "`n"

    if ($NetworkText -notmatch '10\.0\.2\.0/24') {
        throw "Existing Quickstart network has an incorrect subnet."
    }

    if ($NetworkText -notmatch '(?im)^[ \t]*DHCP(?:[ \t]+(?:Enabled|Server))?:[ \t]*(Yes|On|Enabled|True)[ \t]*$') {
        throw "Quickstart DHCP status could not be verified."
    }

    if ($NetworkText -match '(?im)^[ \t]*Enabled:[ \t]*(No|Off|Disabled|False)[ \t]*$') {
        throw "Quickstart is explicitly disabled."
    }
    if ($NetworkText -notmatch '(?im)^[ \t]*Enabled:') {
        Write-Log "VirtualBox does not report Enabled in this listing; explicit enable command will be used." "WARN"
    }

    if ($NetworkText -match '(?im)^\s*\S+:(tcp|udp):') {
        throw "Quickstart contains port-forwarding rules. Manual review required."
    }

    $NetworkText | Set-Content -LiteralPath (
        Join-Path $Evidence "CS3-NAT-Network.txt"
    )

    return $true
}

# ============================================================
# START DEPLOYMENT
# ============================================================

Clear-Host

try {

    Start-Transcript -Path $TranscriptFile | Out-Null
    $TranscriptStarted = $true

    Write-Host "============================================" `
        -ForegroundColor Cyan

    Write-Host " CAREER SIMULATION 3 - DEPLOYMENT V3.3" `
        -ForegroundColor Cyan

    Write-Host "============================================" `
        -ForegroundColor Cyan

    # --------------------------------------------------------
    # STEP 01 - Verify project files
    # --------------------------------------------------------

    Start-Step "01/11 - Verify project files"

    foreach ($Machine in $Machines) {

        $OVAPath = Join-Path $Root $Machine.OVA

        if (!(Test-Path -LiteralPath $OVAPath -PathType Leaf)) {
            throw "Required appliance missing: $OVAPath"
        }

        $File = Get-Item -LiteralPath $OVAPath

        Write-Log (
            "Found: {0} | {1:N2} GiB" -f
            $File.Name,
            ($File.Length / 1GB)
        ) "OK"
    }

    Complete-Step

    # --------------------------------------------------------
    # STEP 02 - Verify host hardware
    # --------------------------------------------------------

    Start-Step "02/11 - Verify host hardware"

    $CPU = Get-CimInstance Win32_Processor |
        Select-Object -First 1

    $Computer = Get-CimInstance Win32_ComputerSystem
    $OS = Get-CimInstance Win32_OperatingSystem
    $Drive = Get-PSDrive -Name C

    $RAM = [math]::Round(
        $Computer.TotalPhysicalMemory / 1GB, 2
    )

    $FreeGB = [math]::Round(
        $Drive.Free / 1GB, 2
    )

    $HostReport = @(
        "Computer: $env:COMPUTERNAME"
        "CPU: $($CPU.Name)"
        "Physical cores: $($CPU.NumberOfCores)"
        "Logical processors: $($CPU.NumberOfLogicalProcessors)"
        "RAM: $RAM GiB"
        "Operating system: $($OS.Caption)"
        "Architecture: $($OS.OSArchitecture)"
        "Firmware virtualization: $($CPU.VirtualizationFirmwareEnabled)"
        "Free storage: $FreeGB GiB"
    )

    $HostReport | Set-Content -LiteralPath (
        Join-Path $Evidence "CS3-Host-Specifications.txt"
    )

    foreach ($Line in $HostReport) {
        Write-Log $Line
    }

    if ($RAM -lt 8) {
        throw "Minimum RAM requirement not met."
    }

    if ($RAM -lt 16) {
        Write-Log "RAM below recommended 16 GB." "WARN"
    }

    if ($FreeGB -lt $MinimumFreeGB) {
        throw "Insufficient storage: $FreeGB GiB available."
    }

    if ($OS.OSArchitecture -notmatch "64") {
        throw "64-bit operating system required."
    }

    if ($OS.Caption -notmatch "Windows (10|11)") {
        throw "Windows 10 or Windows 11 required."
    }

    if (!$CPU.VirtualizationFirmwareEnabled) {
        Write-Log "Firmware virtualization could not be confirmed." "WARN"
    }

    Complete-Step

    # --------------------------------------------------------
    # STEP 03 - Verify VirtualBox
    # --------------------------------------------------------

    Start-Step "03/11 - Locate and verify VirtualBox"

    $script:VBox = Join-Path $env:ProgramFiles `
        "Oracle\VirtualBox\VBoxManage.exe"

    if (!(Test-Path -LiteralPath $script:VBox)) {

        $Command = Get-Command VBoxManage.exe `
            -ErrorAction SilentlyContinue

        if (!$Command) {
            throw "VBoxManage.exe not found."
        }

        $script:VBox = $Command.Source
    }

    Write-Log "VirtualBox executable: $script:VBox"

    Invoke-VBox -Arguments @("--version") |
        Out-Null

    New-Item -ItemType Directory `
        -Path $VMStorage -Force | Out-Null

    $ExistingNames = @(Get-VMNames)

    $ExistingNames | Set-Content -LiteralPath (
        Join-Path $Evidence "CS3-Existing-VM-Inventory.txt"
    )

    Complete-Step

    # --------------------------------------------------------
    # STEP 04 - Detect running machines
    # --------------------------------------------------------

    Start-Step "04/11 - Detect running virtual machines"

    $Running = @(Get-VMNames -Running)

    @(
        "Timestamp: $(Get-Date)"
        "Running VMs before deployment:"
        $Running
    ) | Set-Content -LiteralPath $ShutdownReport

    if ($Running.Count -eq 0) {

        Write-Log "No running virtual machines detected." "OK"

    } else {

        Write-Log "Detected $($Running.Count) running VMs." "WARN"

        foreach ($Name in $Running) {

            if ($Name -in $ShutdownOrder) {
                Write-Log "Scheduled for graceful shutdown: $Name"
            } else {
                Write-Log "Unrelated VM preserved: $Name" "WARN"
            }
        }
    }

    Complete-Step

    # --------------------------------------------------------
    # STEP 05 - Automatically shut down existing lab VMs
    # --------------------------------------------------------

    Start-Step "05/11 - Graceful shutdown of existing lab machines"

    foreach ($VM in $ShutdownOrder) {

        $Running = @(Get-VMNames -Running)

        if ($VM -notin $Running) {
            Write-Log "$VM is not running. Skipping."
            continue
        }

        if (!$AutoShutdown) {
            throw "Automatic shutdown disabled. $VM is running."
        }

        Stop-VMGracefully `
            -Name $VM `
            -Timeout $ShutdownTimeout
    }

    # Confirm all authorized lab machines have stopped.

    $Remaining = @(Get-VMNames -Running)

    $RemainingLabVMs = @(
        $Remaining | Where-Object {
            $_ -in $ShutdownOrder
        }
    )

    if ($RemainingLabVMs.Count -gt 0) {
        throw "Lab VMs still running: $($RemainingLabVMs -join ', ')"
    }

    $AvailableRAM = [math]::Round(
        (Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory /
        1MB, 2
    )

    Write-Log "Available physical RAM: $AvailableRAM GiB"

    if ($Remaining.Count -gt 0) {

        Write-Log (
            "Unrelated running VMs preserved: " +
            ($Remaining -join ", ")
        ) "WARN"
    }

    Add-Content -LiteralPath $ShutdownReport -Value @(
        ""
        "Shutdown phase completed: $(Get-Date)"
        "Remaining running VMs:"
        $Remaining
    )

    Write-Log "Existing lab shutdown verified." "OK"

    Complete-Step

    # --------------------------------------------------------
    # STEP 06 - Create or validate Quickstart NAT network
    # --------------------------------------------------------

    Start-Step "06/11 - Configure Quickstart NAT network"

    # Check other registered VMs for network conflicts.
    # Do not alter unrelated machine configurations.

    foreach ($VM in @(Get-VMNames)) {

        if ($VM -in $Machines.Name) {
            continue
        }

        $Info = Get-VMInfo -Name $VM

        foreach ($Key in $Info.Keys) {

            if ($Key -match '^nic(\d+)$') {

                $Adapter = $Matches[1]

                if ($Info[$Key] -eq "natnetwork") {

                    $Attached = @(
                        $Info["nat-network$Adapter"],
                        $Info["natnet$Adapter"],
                        $Info["nat-network-name$Adapter"]
                    )

                    if ($NetworkName -in $Attached) {
                        throw "Existing VM '$VM' is attached to Quickstart. Manual network review required."
                    }

                    if (!($Attached | Where-Object { $_ })) {
                        throw "Could not verify the NAT network attached to '$VM'."
                    }
                }
            }
        }
    }

    $NetworkExists = Confirm-LabNetwork

    if (!$NetworkExists) {

        Invoke-VBox -Arguments @(
            "natnetwork", "add",
            "--netname=$NetworkName",
            "--network=$Subnet",
            "--dhcp=on",
            "--ipv6=off",
            "--enable"
        ) | Out-Null

        Write-Log "Quickstart NAT network created." "OK"

        if (!(Confirm-LabNetwork)) {
            throw "Created network could not be verified."
        }

    } else {

        Invoke-VBox -Arguments @("natnetwork", "modify", "--netname=$NetworkName", "--enable") | Out-Null
        Write-Log "Existing Quickstart network validated and enabled." "OK"
    }

    Complete-Step

    # --------------------------------------------------------
    # STEP 07 - Import CTF appliances
    # --------------------------------------------------------

    Start-Step "07/11 - Import CTF appliances"

    $ImportedThisRun = @()

    foreach ($Machine in $Machines) {

        $VMName = $Machine.Name
        $OVAPath = Join-Path $Root $Machine.OVA

        $Registered = @(Get-VMNames)

        if ($VMName -in $Registered) {

            $Info = Get-VMInfo -Name $VMName

            if ($Info["VMState"] -ne "poweroff") {
                throw "$VMName must be powered off."
            }

            $ExpectedFolder = Join-Path $VMStorage $VMName

            if (
                !$Info["CfgFile"] -or
                !$Info["CfgFile"].StartsWith(
                    "$ExpectedFolder\",
                    [System.StringComparison]::OrdinalIgnoreCase
                )
            ) {
                throw "Existing VM configuration is outside the expected directory."
            }

            Write-Log "Existing VM retained: $VMName" "WARN"
            continue
        }

        $Destination = Join-Path $VMStorage $VMName

        if (Test-Path -LiteralPath $Destination) {
            throw "Possible incomplete import: $Destination. No files deleted."
        }

        Invoke-VBox -Arguments @(
            "import", $OVAPath,
            "--vsys", "0",
            "--vmname", $VMName,
            "--basefolder", $VMStorage
        ) | Out-Null

        $ImportedThisRun += $VMName

        Write-Log "Imported: $VMName" "OK"
    }

    Complete-Step

    # --------------------------------------------------------
    # STEP 08 - Configure VM networking
    # --------------------------------------------------------

    Start-Step "08/11 - Configure VM networking"

    foreach ($Machine in $Machines) {

        $VMName = $Machine.Name

        Invoke-VBox -Arguments @(
            "modifyvm", $VMName,
            "--nic1=natnetwork",
            "--nat-network1=$NetworkName",
            "--cableconnected1=on",
            "--nicpromisc1=deny",
            "--clipboard-mode=disabled",
            "--drag-and-drop=disabled"
        ) | Out-Null

        $Info = Get-VMInfo -Name $VMName

        # Disable additional network adapters.

        foreach ($Key in $Info.Keys) {

            if ($Key -match '^nic([2-9]|[1-9]\d+)$') {

                $Adapter = $Matches[1]

                if ($Info[$Key] -ne "none") {

                    Invoke-VBox -Arguments @(
                        "modifyvm", $VMName,
                        "--nic$Adapter=none"
                    ) | Out-Null

                    Write-Log "Disabled extra adapter $Adapter on $VMName"
                }
            }
        }

        $Info = Get-VMInfo -Name $VMName

        if ($Info["nic1"] -ne "natnetwork") {
            throw "$VMName adapter 1 is not NAT Network."
        }

        $AttachedNetwork = @(
            $Info["nat-network1"],
            $Info["natnet1"],
            $Info["nat-network-name1"]
        )

        if ($NetworkName -notin $AttachedNetwork) {
            throw "$VMName NAT network attachment could not be verified."
        }

        if ($Info["cableconnected1"] -ne "on") {
            throw "$VMName virtual network cable is disconnected."
        }

        Write-Log "$VMName network verified." "OK"
    }

    Complete-Step

    # --------------------------------------------------------
    # STEP 09 - Create baseline snapshots
    # --------------------------------------------------------

    Start-Step "09/11 - Create baseline snapshots"

    foreach ($Machine in $Machines) {

        $VMName = $Machine.Name

        $Snapshots = @(
            Invoke-VBox -Arguments @(
                "snapshot", $VMName,
                "list", "--machinereadable"
            )
        )

        $SnapshotText = $Snapshots -join "`n"

        $Pattern = (
            '(?m)^SnapshotName(?:-\d+(?:-\d+)*)?="' +
            [regex]::Escape($SnapshotName) +
            '"$'
        )

        if ($SnapshotText -match $Pattern) {

            Write-Log "$VMName baseline already exists." "OK"

        } else {

            if ($VMName -notin $ImportedThisRun -and !$ConfirmUnbootedImports) {
                throw "$VMName already existed without a verified baseline. Manual inspection required before labeling it clean."
            }

            if ($VMName -notin $ImportedThisRun) {
                Write-Log "Operator confirmed existing import was never booted: $VMName" "WARN"
            }
            Invoke-VBox -Arguments @(
                "snapshot", $VMName,
                "take", $SnapshotName,
                "--description",
                "CS3 clean baseline after import and configuration."
            ) | Out-Null

            Write-Log "Baseline snapshot created: $VMName" "OK"
        }
    }

    Complete-Step

    # --------------------------------------------------------
    # STEP 10 - Export deployment evidence
    # --------------------------------------------------------

    Start-Step "10/11 - Generate deployment evidence"

    foreach ($Machine in $Machines) {

        $VMName = $Machine.Name

        Invoke-VBox -Arguments @(
            "showvminfo", $VMName
        ) | Set-Content -LiteralPath (
            Join-Path $Evidence "$VMName-Configuration.txt"
        )

        Invoke-VBox -Arguments @(
            "showvminfo", $VMName,
            "--machinereadable"
        ) | Set-Content -LiteralPath (
            Join-Path $Evidence "$VMName-Raw-Configuration.txt"
        )

        Invoke-VBox -Arguments @(
            "snapshot", $VMName, "list"
        ) | Set-Content -LiteralPath (
            Join-Path $Evidence "$VMName-Snapshots.txt"
        )

        Write-Log "Evidence exported: $VMName" "OK"
    }

    Complete-Step

    # --------------------------------------------------------
    # STEP 11 - Start and verify CTF machines
    # --------------------------------------------------------

    Start-Step "11/11 - Start and verify CTF machines"

    if ($StartVMs) {

        $RequiredRAM = 0

        foreach ($Machine in $Machines) {

            $Info = Get-VMInfo -Name $Machine.Name
            $RequiredRAM += [int]$Info["memory"]
        }

        $AvailableMB = (
            Get-CimInstance Win32_OperatingSystem
        ).FreePhysicalMemory / 1KB

        # Preserve 2 GB of immediately available host memory.

        if ($AvailableMB -lt ($RequiredRAM + 2048)) {
            throw "Insufficient available RAM to start both CTF machines while preserving host memory."
        }

        foreach ($Machine in $Machines) {

            $VMName = $Machine.Name

            Invoke-VBox -Arguments @(
                "startvm", $VMName,
                "--type", "gui"
            ) | Out-Null

            $Info = Get-VMInfo -Name $VMName

            if ($Info["VMState"] -ne "running") {
                throw "$VMName did not enter the running state."
            }

            Write-Log "$VMName is running." "OK"
        }

        Invoke-VBox -Arguments @(
            "list", "runningvms"
        ) | Set-Content -LiteralPath (
            Join-Path $Evidence "CS3-Running-VMs.txt"
        )

    } else {

        Write-Log "Automatic startup disabled." "WARN"
    }

    Complete-Step

    $DeploymentSucceeded = $true

    # --------------------------------------------------------
    # SUCCESS SUMMARY
    # --------------------------------------------------------

    Write-Host "`n============================================" `
        -ForegroundColor Green

    Write-Host " DEPLOYMENT COMPLETED SUCCESSFULLY" `
        -ForegroundColor Green

    Write-Host "============================================" `
        -ForegroundColor Green

    Write-Host "Completed steps: 11/11"
    Write-Host "Network: $NetworkName"
    Write-Host "Subnet: $Subnet"
    Write-Host "VM storage: $VMStorage"
    Write-Host "Evidence: $Evidence"
    Write-Host "Deployment log: $LogFile"
    Write-Host "Shutdown report: $ShutdownReport"

    Write-Log "Deployment completed successfully." "OK"

}
catch {

    $ErrorRecord = $_

    $FailureReport = @(
        "============================================"
        " CAREER SIMULATION 3 - DEPLOYMENT FAILURE"
        "============================================"
        ""
        "Timestamp: $(Get-Date)"
        "Computer: $env:COMPUTERNAME"
        "Failed step: $script:CurrentStep"
        "Last completed step: $script:LastCompleted"
        "Last command: $script:LastCommand"
        "Native exit code: $script:LastExitCode"
        ""
        "ERROR MESSAGE:"
        $ErrorRecord.Exception.Message
        ""
        "ERROR CATEGORY:"
        $ErrorRecord.CategoryInfo.ToString()
        ""
        "ERROR ID:"
        $ErrorRecord.FullyQualifiedErrorId
        ""
        "SCRIPT POSITION:"
        $ErrorRecord.InvocationInfo.PositionMessage
        ""
        "SCRIPT LINE:"
        "$($ErrorRecord.InvocationInfo.ScriptLineNumber)"
        ""
        "STACK TRACE:"
        $ErrorRecord.ScriptStackTrace
        ""
        "Deployment log: $LogFile"
        "Transcript: $TranscriptFile"
        "Checkpoint: $CheckpointFile"
        "Shutdown report: $ShutdownReport"
        ""
        "No automatic rollback or deletion performed. See shutdown report for any fallback actions."
    )

    $FailureReport | Set-Content -LiteralPath $ErrorFile

    Add-Content -LiteralPath $LogFile `
        -Value $FailureReport

    foreach ($Line in $FailureReport) {
        Write-Host $Line -ForegroundColor Red
    }

    Write-Host "`nError report saved to:" `
        -ForegroundColor Yellow

    Write-Host $ErrorFile

    Write-Host "`nDeployment stopped safely." `
        -ForegroundColor Yellow

}
finally {

    if ($TranscriptStarted) {
        Stop-Transcript | Out-Null
    }
}

# ============================================================
# FINAL STATUS
# ============================================================

Invoke-Item -LiteralPath $Evidence

if (!$DeploymentSucceeded) {
    Write-Warning "Deployment incomplete. Review the error report."
    exit 1
}
exit 0
