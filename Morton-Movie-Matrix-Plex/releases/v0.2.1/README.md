# Morton Movie Matrix (Plex) | v0.2.1 preview (no WSL)

**One Windows PowerShell entry point:** install Ubuntu Server from the verified ISO, provision Docker Engine, deploy Plex, and check that Plex responds. Optionally include Radarr and Sonarr or export a reusable base OVA before Docker/Plex are installed. No downloader, indexers, Plex claim tokens, movies, LAN ports, router rules, or business/Wazuh VM changes are included.

## 1. Windows prerequisites (driver and tools are not installed by the script)
- VirtualBox 7.1 or 7.2; Windows PowerShell 5.1 or PowerShell 7; Windows OpenSSH Client.
- **No WSL, dual boot, or host Linux installation.** Ubuntu and its Bash/Docker components run in VirtualBox only.
- For **unattended ISO mode**, use the verified Ubuntu Server **24.04.4 amd64** ISO and [MSYS2's Windows xorriso](https://packages.msys2.org/packages/xorriso). Install [MSYS2 for Windows](https://www.msys2.org/) from its official source, follow its update steps, open the **MSYS2 MSYS** terminal once to run `pacman -S xorriso`, then return to Windows PowerShell. The script detects `C:\msys64\usr\bin\xorriso.exe`; use `-XorrisoPath` for a different MSYS2 install location. PowerShell calls the Windows executable directly.
- If you don't want another Windows utility, use the **VirtualBox + OVA route** below. It has one manual Ubuntu installation, then PowerShell automates the remaining steps. It needs only VirtualBox and Windows OpenSSH.
- Keep VM storage and staging (including the second, temporary ISO) out of OneDrive. Allow roughly 15 GB free for the first run, more to store media or an export; the system disk is 40 GB dynamically allocated by default. Keep the setup OVA private. It contains an admin public key and installed OS, not private keys, Plex settings, or movie files.
- Use an Ed25519 SSH key you control. The default public key is `$HOME\.ssh\id_ed25519.pub`. If it doesn't exist, create a dedicated key with the command below. Do not overwrite other keys. Only the public key enters the VM. The VM uses key-only SSH; that guest admin has sudo without a guest password and Docker access (both confer root-equivalent control). Protect its private key with a passphrase and don't send it in chat.

```powershell
ssh-keygen -t ed25519 -f "$HOME\.ssh\mortons-plex"
```

## 2. Preview, then apply (recommended, no VirtualBox wizard)

Extract the whole ZIP and open PowerShell in the extracted directory. Substitute your ISO path; the screenshot showed that yours passed the official hash check.

```powershell
$iso = 'C:\path\to\ubuntu-24.04.4-live-server-amd64.iso'
$pub = "$HOME\.ssh\mortons-plex.pub"
.\Deploy-MortonMovieMatrix.ps1 -IsoPath $iso -SshPublicKeyPath $pub
.\Deploy-MortonMovieMatrix.ps1 -IsoPath $iso -SshPublicKeyPath $pub -Apply
```

The second call prepares a new ISO using the Windows xorriso executable, creates only the new VM, installs Ubuntu unattended onto its new virtual disk, checks the installer completion marker, ejects the custom ISO, snapshots, boots the installed guest, and provisions Docker and Plex from the official repositories/images. It waits for Plex's local `/identity` health endpoint. If an operation fails, it stops and preserves the VM and diagnostic files. Do not rename/delete an existing VM just to clear a name collision. The deployer prints the staging/log directory; the remastered ISO can be removed manually **after** verified installation and virtual DVD detachment.

Optional apply flags: `-Organizers` enables the Radarr/Sonarr containers; `-ExportOvaPath D:\VM-Assets\Ubuntu-Plex-Base.ova` exports a reusable, **pre-Plex** appliance (parent must exist); `-NatSubnet 10.78.31.0/24` picks another unused subnet; `-SshPort 2223` selects a different host loopback port. You can combine these options. Don’t run two instances against the same VM or port.

## 3. Deploy a previously prepared OVA

**No xorriso or host Linux is needed.** Either use the clean OVA exported by this kit, or create one with the verified stock ISO in VirtualBox. For the latter, install Ubuntu in a new disposable VM named `PLEX-UBUNTU-BASE` with plain NAT and a fresh virtual disk. Set the **Ubuntu hostname** to `plex-media-01` and use `mediaadmin` or your chosen admin. Enable OpenSSH and enroll your Windows public key from the VM console before exporting. Note the guest's Ed25519 host fingerprint from the console with `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub`. Disconnect the ISO, shut down that guest normally, and export only that one VM as an OVA to an unsynced local folder. Don't use an existing Wazuh or Career Sim VM.

Preview, then import (add `-Apply` to the second run). The OVA route creates a new VM, sets private per-VM NAT, verifies the loopback SSH forward and takes a snapshot before booting.

```powershell
$ova = 'D:\VM-Assets\Ubuntu-Plex-Base.ova'
$hash = (Get-FileHash -LiteralPath $ova -Algorithm SHA256).Hash # record at export; reuse the recorded hash for subsequent imports
.\Deploy-MortonMovieMatrix.ps1 -OvaPath $ova -ExpectedOvaSha256 $hash
.\Deploy-MortonMovieMatrix.ps1 -OvaPath $ova -ExpectedOvaSha256 $hash -Apply
```

An OVA produced by this kit runs the first-boot service automatically. For a **stock Ubuntu OVA** you prepared yourself, run the following after it boots. Compare the SSH prompt with the guest fingerprint you recorded. The setup command uses the guest admin's normal sudo prompt; it never asks for or stores a Windows password.

```powershell
.\Configure-MatrixGuest.ps1 -SshIdentity "$HOME\.ssh\mortons-plex"
.\Configure-MatrixGuest.ps1 -SshIdentity "$HOME\.ssh\mortons-plex" -Apply
```

Add `-Organizers` to the configure step if desired. Match `-GuestUser`, `-ExpectedGuestHostname` and `-SshPort` to that VM if you changed the defaults. Keep a stock OVA private. It may contain the guest account and SSH host identity; don't share it or boot duplicate copies as a permanent setup without regenerating their host identities.

## 4. Claim Plex and play one file (account step is intentionally manual)

Use the SSH fingerprint printed in the first-boot serial log. Force the Ed25519 host algorithm so the prompt matches the recorded fingerprint; do not accept a mismatch. On a replacement VM/OVA, verify the new fingerprint independently via its console or a private record before updating Windows known hosts. For the dedicated key created above:

```powershell
ssh -N -o ExitOnForwardFailure=yes -o HostKeyAlgorithms=ssh-ed25519 -i "$HOME\.ssh\mortons-plex" -p 2222 -L 127.0.0.1:32400:127.0.0.1:32400 mediaadmin@127.0.0.1
```

Keep that window open. In a second window, SSH to the guest with the same key/user/port (omit `-N` and `-L`). In the guest:

```bash
cd ~/plex-deploy
read -rsp 'Plex claim token: ' PLEX_CLAIM; echo
PLEX_CLAIM="$PLEX_CLAIM" bash bootstrap-guest.sh up
unset PLEX_CLAIM
```

Get the temporary token directly from [plex.tv/claim](https://www.plex.tv/claim); do not paste it into chat, a file, or a command line. Open [Plex Web](http://127.0.0.1:32400/web), verify it was claimed, and leave Remote Access and Relay off. Run `bash bootstrap-guest.sh up` again without the token to remove it from the container environment and verify Plex opens again. Add one authorized test video under `~/plex-media/library/movies`, and add `/data/movies` as the Plex library. Confirm playback and whether it Direct Plays, then restart the VM and confirm the library persists. With organizers enabled, add additional local SSH forwards for 7878 and 8989 and turn on authentication in those apps; no downloader is configured.

## Networking and troubleshooting
- The guest uses **per-VM VirtualBox NAT** with DHCP in `10.78.30.0/24`, not the shared QuickStart NAT network, not bridged, and not a VLAN. Windows routes are checked for overlaps before import/create. Also check planned VLANs and any VPN not currently connected. This leaves Windows internet access unchanged; the VM needs outgoing internet to install packages and download containers.
- The only VirtualBox port mapping is Windows loopback SSH. Plex/Radarr/Sonarr listen on guest loopback and are accessed with SSH tunnels. Nothing listens for your TV/LAN clients yet. NAT is not an outbound firewall: do not run this on a work or business network; build firewall/VLAN rules separately for that later.
- See the PowerShell staging directory for serial logs. For guest setup, use `sudo journalctl -u morton-movie-matrix -b` and `sudo cat /var/log/morton-movie-matrix.log`. Fix the underlying issue and retry the provisioning via `sudo systemctl restart morton-movie-matrix`, not by rerunning the importer. The configuration marker is written only after Plex responds locally. User profile, claims and actual playback require live verification.
- Test record: see TEST-NOTES.md for the checks and remaining live validation. A PowerShell preview does not prove a Windows VirtualBox boot.

References: [Ubuntu autoinstall](https://canonical-subiquity.readthedocs-hosted.com/en/latest/tutorial/providing-autoinstall.html), [VirtualBox per-VM NAT settings](https://docs.oracle.com/en/virtualization/virtualbox/7.2/user/networkingdetails.html#nat_address_config), [Docker Engine on Ubuntu](https://docs.docker.com/engine/install/ubuntu/), [official Plex container](https://github.com/plexinc/pms-docker).
