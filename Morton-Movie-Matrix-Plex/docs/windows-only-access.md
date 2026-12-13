# Deployment log: from SSH tunnels to Windows-only browser access

## Intent and setup

Use a standalone Ubuntu Server VirtualBox VM on Windows to host Plex and organize owned/authorized media. Keep Windows native, keep other lab VMs untouched, and build toward a rack with separate personal and business networks. Deploy Plex first; add Radarr and Sonarr without downloads, indexers, or public exposure.

## Pitfalls and workarounds

| What we hit | What worked |
| --- | --- |
| The original ISO-remaster preview relied on WSL; Windows wasn't supposed to run Linux. | Rebuilt the preview without WSL. The live run took the simpler stock ISO route entirely inside VirtualBox, exported a clean Ubuntu OVA, checked the recorded SHA-256, imported with PowerShell, and snapshotted before first boot. The Windows xorriso option is only for unattended ISO remastering and was not used on the live host. |
| Windows restricted a downloaded organizer script. | After verifying the expected script, unblocked that file only and used process-scoped `RemoteSigned`. No permanent relaxation of Windows policy; no blanket unblock. |
| The VirtualBox guest captured the pointer; the Ubuntu console didn't paste reliably even with the clipboard setting enabled. | The default Windows VirtualBox Host key is Right Ctrl. The console workaround used VirtualBox keyboard injection for short input, with Enter handled separately. Once key-only SSH was usable, an interactive `ssh` login from PowerShell replaced clipboard injection entirely. Bash belongs at the Ubuntu prompt, not the Windows PowerShell prompt. A visible `^[[200~` prefix indicates a failed paste; cancel the line and re-enter cleanly. |
| The Ubuntu installer disabled password authentication in its SSH setup choices. | Kept the safer key-only design. Compared the enrolled public key in the guest, confirmed public-key authentication, and disabled SSH password and keyboard-interactive login. Ubuntu sudo/console password is separate from SSH. Verified the SSH server host fingerprint independently before trusting it. |
| Plex initially reset the health connection during startup; setup showed an optional subscription offer. | Waited for local Plex health and opened the local Web UI. Skipped the optional offer for the local test. No install or purchase was needed beyond the existing stack. |
| The media file was uploaded, but the Libraries page still showed zero immediately after Add Library. | Verified the file in the Plex folder picker at `/data/movies`; a refresh showed the change had saved. A second add created a duplicate, which was removed at the library level rather than deleting any files. Account sharing was not needed for local playback. |
| After a reboot, Chrome reported `ERR_CONNECTION_REFUSED` at the old Windows port 32400. | The Windows listener belonged to the temporary SSH process; reopening the tunnel was a useful diagnostic, not the permanent fix. Kept Docker on guest loopback and added persistent systemd proxies and VirtualBox Windows-loopback rules. Plex moved to Windows port 32401. |
| Radarr and Sonarr originally required another terminal running SSH. | Used the same persistent proxy + loopback pattern for both, preserving their browser ports (7878 and 8989) and Forms authentication. The SSH client is only needed to administer the guest or run setup. |
| Both root folders reported the same 9.4 GiB free. | `df` and `lsblk` confirmed both were on the Ubuntu root filesystem. Plan a separate dynamically allocated data VDI; keep the current library and app state intact until mount and migration can be verified. |

## Connection map and reproduction

| App | Windows host (loopback) | Ubuntu guest address | Docker (guest loopback) |
| --- | --- | --- | --- |
| Plex | TCP 32401 | TCP 32401 | TCP 32400 |
| Radarr | TCP 7878 | TCP 17878 | TCP 7878 |
| Sonarr | TCP 8989 | TCP 18989 | TCP 8989 |

1. After initial Plex setup and playback, optionally start the organizers, without bringing Plex down: `cd ~/plex-deploy && docker compose --profile organizers config --quiet && docker compose --profile organizers up -d --no-deps radarr sonarr`. Use a temporary Windows loopback SSH tunnel for the first setup if the permanent rules are not installed yet.
2. Each organizer uses Forms with **Authentication Required: Enabled**. Verify both with a fresh browser session. Add `/movies` in Radarr and `/tv` in Sonarr. Plex sees `/data/movies` and `/data/tv`. Leave renaming off, and don't configure a downloader or indexer in this baseline.
3. Close the temporary tunnels to free the Windows ports. Check the Ubuntu guest IPv4 independently (`hostname -I` in the guest). Run [the PowerShell wrapper](../Enable-MatrixLocalAccess.ps1) in preview, then with `-Apply`. It refuses overlapping ports/rules, requires an existing trusted SSH host key, and validates the new proxies before shutting down. Its [guest script](../guest/configure-local-access.sh) uses systemd and does not modify Compose mounts or require copying into the VirtualBox console.
4. After the VM boots, open the three Windows loopback addresses with tunnels closed. Verify Plex's library, play the same test file, then verify both admin sign-ins in Incognito. Do not record credentials, auth redirects, tokens, API keys, private file names, raw IP screenshots, app databases or VM images in the public repo.

## Verification record

- **Live, Dec. 12 Eastern:** stock Ubuntu guest, OVA import/hash check and pre-boot snapshot; initial Plex playback through SSH; graceful power-off; browser access to Plex and its existing library via port 32401 after reboot; running organizer containers with loopback-only Docker bindings; login checks, root folders, and renaming disabled; user confirmed all three came back and both organizer logins worked after the permanent forwarding update.
- **Source checks for v0.2.2:** PowerShell syntax and mocked preview/apply checked port and adapter guardrails, shutdown-before-forwarding order, and reruns without duplicate rules. Bash fixtures checked wrong-IP and stopped-container rejection, all three proxy routes, and Plex-only mode. Version archive checks confirmed idempotence and checksums.
- **Not verified:** Windows boot auto-start of VirtualBox, LAN/TV/public playback, authoritative LAN isolation tests, storage migration, backups/restore, Direct Play versus transcoding, or any downloader. Public screenshots and account data are intentionally not included. The polished v0.2.2 wrapper is a reproduction of the live workaround, not a claim that this exact file ran on Windows.
- **Next:** add the separate 250 GiB virtual data disk, copy rather than move on the first pass, verify the mount by UUID, and retest playback and organizer paths before cleaning up the original media copy.

## Troubleshoot or roll back

- If the new browser port refuses a connection, verify that the correct VM booted, the relevant Windows rule still binds to `127.0.0.1`, and the rule's destination matches the current guest IPv4. The old loopback SSH administration rule is left untouched.
- Inside Ubuntu, `docker compose --profile organizers ps` from `~/plex-deploy` shows container status. `systemctl status matrix-plex-local.socket matrix-radarr-local.socket matrix-sonarr-local.socket` checks the listeners without printing app credentials. Use current-boot unit logs to distinguish socket activation from app startup.
- To roll back, use a normal shutdown and remove **only** the added `PlexLocal`, `RadarrLocal`, and/or `SonarrLocal` rules from the named VM in VirtualBox. Leave the SSH rule intact. After boot, disable the corresponding `matrix-*-local.socket` units and stop their services; do not delete app data, Compose mounts, or library files. Use the old Windows-loopback SSH tunnels for access if needed.

References: [VirtualBox NAT forwarding](https://docs.oracle.com/en/virtualization/virtualbox/7.2/user/networkingdetails.html), [systemd socket proxy](https://www.freedesktop.org/software/systemd/man/latest/systemd-socket-proxyd.html), [Docker restart policies](https://docs.docker.com/engine/containers/start-containers-automatically/), [Radarr settings](https://wiki.servarr.com/radarr/settings), [Sonarr settings](https://wiki.servarr.com/sonarr/settings).
