# Morton Movie Matrix (Plex) | Deployment framework v0.1.0

**Checkpoint: December 12, 2026.** First goal: boot a clean, standalone VirtualBox guest on a Windows host, play a local video in Plex, and capture evidence. No host changes, VM boot, or Plex sign-in have been performed.

## Project decisions
- **Plex** plays your local library; **Radarr** organizes movies; **Sonarr** organizes shows. The third app from your walkthrough appeared to be **NZBGet**, a Usenet download client. It stays out of this build. **Prowlarr** manages indexers, not downloads; **Seerr** is a later request interface. Neither is needed for local playback.
- Start with Ubuntu Server 24.04 LTS, 4 vCPU and 8 GB RAM. Pick a locally stored, trusted, single-VM OVA and use a standard DHCP guest NIC. An Ubuntu ISO is an installer, not an OVA: if you don't have a base OVA, first install Ubuntu from its [official ISO](https://ubuntu.com/download/server) in a clean disposable VM, enable OpenSSH with key auth, shut down, and export it as a single OVA via VirtualBox. Do not use a Career Sim appliance. Keep the VM and app state out of synced OneDrive, but keep sanitized evidence and source there if you like.
- The VM uses plain NAT and a single Windows-loopback SSH forward, not the earlier bridged proposal and not the QuickStart lab NAT Network. Only this VM is touched. NAT protects against unsolicited access but does **not** block the guest from reaching nearby networks; do not run this on a business or work segment. No router forwards, remote Plex access, or auto-downloads are part of this build.

## 01 | Windows host: preview, import, checkpoint, boot
Extract the ZIP into its own folder. In PowerShell, from that folder:

```powershell
.\Deploy-PlexVM.ps1 -OvaPath "D:\VM-Assets\Ubuntu-Plex-Base.ova"
.\Deploy-PlexVM.ps1 -OvaPath "D:\VM-Assets\Ubuntu-Plex-Base.ova" -Apply -Start
```

Replace the example path. Add `-ExpectedSha256` only with a trusted reference hash. Omit `-Start` if you want to inspect the imported VM before boot. The wrapper previews import, refuses a VM or target folder with the same name, uses one NAT adapter, refuses unexpected inherited forwarding or shares, and snapshots before boot. On failure it stops and leaves the partial VM for review. Never delete or overwrite a VM to make a rerun pass. If SSH doesn't answer, use the VM console to confirm DHCP, sshd, and your intended SSH key. First time, compare the SSH host key against the VM console before accepting it. Keep the guest patched.

## 02 | Ubuntu guest: start Plex only
Install [Docker Engine and the Compose plugin](https://docs.docker.com/engine/install/ubuntu/) in the guest, with Docker Engine 28+ for the loopback binding used here. Use a non-root guest account with Docker access. Docker access itself is privileged; grant it only to your admin account.

On Windows, copy the guest folder over the loopback SSH port:
```powershell
scp -P 2222 -r .\guest YOUR_GUEST_USER@127.0.0.1:~/plex-deploy
ssh -p 2222 YOUR_GUEST_USER@127.0.0.1
```

In the guest, validate then download the official Plex container image before you generate a short-lived claim token:
```bash
cd ~/plex-deploy
bash bootstrap-guest.sh check
docker compose pull plex
```

For the first start with bridge networking, get a short-lived token from [plex.tv/claim](https://www.plex.tv/claim). Paste it in the masked shell prompt, not .env or chat:
```bash
read -rsp 'Plex claim token: ' PLEX_CLAIM; echo
PLEX_CLAIM="$PLEX_CLAIM" bash bootstrap-guest.sh up
unset PLEX_CLAIM
```

From a second Windows PowerShell window, keep this tunnel open:
```powershell
ssh -N -o ExitOnForwardFailure=yes -p 2222 -L 127.0.0.1:32400:127.0.0.1:32400 YOUR_GUEST_USER@127.0.0.1
```

Open http://127.0.0.1:32400/web in Chrome. Confirm the server is claimed and leave **Remote Access** and **Relay** off for this lab. After claiming, rerun `bash bootstrap-guest.sh up` without the token to recreate the container using its persisted config and remove the token from container settings. Check that the server still opens. Do not capture `docker inspect`, config files, claim output, or account details for the portfolio. If using a custom SSH port, change each Windows command above. If local port 32400 is taken, stop the other local listener for setup.

## 03 | Prove playback and persistence
The default guest paths are `~/plex-media/library/movies` and `~/plex-media/library/tv`; in Plex, the corresponding paths are `/data/movies` and `/data/tv`. Add one self-created, public-domain, or otherwise authorized test file. Confirm playback and check whether it Direct Plays before buying hardware or assuming VM GPU access. Restart the guest and confirm the library remains. Save a clean baseline snapshot after verification; snapshot is not a backup. Back up Plex config and media separately; test one restore with synthetic media. Run `docker compose ps` and save the image digests for a reproducible portfolio version. Starter image tags are intentionally unpinned; pin known-good digests after verification. No subscriptions are changed; compare actual library coverage and storage costs first.

## 04 | Optional organizers (no downloader)
After Plex works, run `bash bootstrap-guest.sh organizers` in the guest. Open these panels using an SSH tunnel, not via LAN or WAN exposure:
```powershell
ssh -N -o ExitOnForwardFailure=yes -p 2222 -L 127.0.0.1:7878:127.0.0.1:7878 -L 127.0.0.1:8989:127.0.0.1:8989 YOUR_GUEST_USER@127.0.0.1
```
Radarr uses `/movies`; Sonarr uses `/tv`. Enable authentication on each panel. Test imports with disposable authorized files before enabling renaming or monitoring a real library. Leave downloads, indexers, and automatic searches unconfigured. If moving to a separate disk/NAS later, mount and verify the actual filesystem first. Keep app databases on a local persistent filesystem and make Plex's library mount read-only. Do not mount business data or shares.

## 05 | Personal rack and portfolio roadmap
| Example zone | Example subnet | Routing rule to prove |
|---|---|---|
| VLAN 20, trusted home clients | 10.78.20.0/24 | May reach the Plex server on TCP 32400 only |
| VLAN 30, personal media | 10.78.30.0/24 | No initiation to business or management; explicitly allow necessary egress |
| VLAN 40, personal admin | 10.78.40.0/24 | Authorized admin may reach Plex VM SSH and management |
| VLAN 50, synthetic business lab | 10.78.50.0/24 | Default-deny both directions with personal zones; no actual customer data |

Example subnets only. Check for overlaps with existing VLANs, VPNs, and home addressing. Implement policy on pfSense or OPNsense, not by placing both workloads on the same flat switch. Keep any future production customer infrastructure separate from the personal rack. Start with the SSH and playback smoke test, then prove allowed and blocked flows with test hosts you own. Only after that consider NAS migration and trusted home TV access. The optional Doom playlist extension should map the 34-entry order to Plex library IDs for titles you have, report missing titles, and never fetch streams.

### Evidence
Use `01-OVA-Preflight`, `02-VM-Boot`, `03-Plex-Playback`, `04-Network-Isolation`, `05-Backup-Restore`. Capture successful hash/import and the pre-boot snapshot; guest SSH tunnel reachability and a Direct Play test; then allowed/blocked VLAN paths and a restore result. Keep originals private. Publish only sanitized screenshots, an example diagram/subnet plan, versioned scripts, a changelog and a test matrix. Never publish OVA/VDI, .env, app databases, tokens, real IPs, or personal media.

### References
- [Oracle VirtualBox 7.2 import options](https://download.virtualbox.org/virtualbox/7.2.6/UserManual.pdf#page=380) and [VirtualBox 7 NAT port-forwarding example](https://download.virtualbox.org/virtualbox/7.0.14/UserManual.pdf#page=145)
- [Official Plex Docker image and claiming instructions](https://github.com/plexinc/pms-docker)
- [Radarr container](https://docs.linuxserver.io/images/docker-radarr/) | [Sonarr container](https://docs.linuxserver.io/images/docker-sonarr/) | [Prowlarr container](https://docs.linuxserver.io/images/docker-prowlarr/) | [Seerr Docs](https://docs.seerr.dev/)
