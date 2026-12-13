# Morton Movie Matrix (Plex)

A personal media server and home-lab portfolio project. The goal is to host media I own or am authorized to use, reduce subscription overlap over time, and practice deploying and segmenting personal services separately from future business infrastructure.

**Current source: v0.2.2. Verified milestone:** Ubuntu inside VirtualBox, local Plex playback, and browser access to Plex, Radarr, and Sonarr after a guest reboot without an SSH tunnel or a PowerShell window left open. No Linux or WSL was installed on Windows. The reusable v0.2.2 wrapper packages the live workaround; see the [verification record](docs/windows-only-access.md#verification-record) for tested and untested items.

| App | Windows address, while the VM is running | Role |
| --- | --- | --- |
| Plex | http://127.0.0.1:32401/web | Play authorized local media |
| Radarr | http://127.0.0.1:7878/ | Organize movies |
| Sonarr | http://127.0.0.1:8989/ | Organize TV |
| SSH | Windows loopback port 2222 | Setup and maintenance only |

## Reproduce the deployment

1. Start with a trusted Ubuntu Server ISO or a clean Ubuntu OVA. The [v0.2.1 deployment guide](releases/v0.2.1/README.md) covers both. The live deployment used the stock ISO **inside** VirtualBox, a clean base OVA, a recorded SHA-256, a PowerShell import, and a pre-boot snapshot. The stock ISO/OVA route needs neither WSL nor xorriso. See [preview test notes](docs/preview-test-notes.md) for the original fixture test scope.
2. Provision with [Configure-MatrixGuest.ps1](Configure-MatrixGuest.ps1). Verify Plex playback with one authorized test clip. Keep account and claims out of screenshots and logs. Use [the runbook](docs/windows-only-access.md) for organizer setup and first-run authentication.
3. With the VM running and the old tunnel closed, use [Enable-MatrixLocalAccess.ps1](Enable-MatrixLocalAccess.ps1) from Windows PowerShell. Substitute the verified guest IPv4. The first call previews. The apply call performs one graceful power cycle of the named guest after checking the guest-side HTTP paths. Use `-PlexOnly` on both calls if the organizers are not installed.

```powershell
$guest = Read-Host 'Verified private IPv4 of the Plex VM'
.\Enable-MatrixLocalAccess.ps1 -GuestAddress $guest
.\Enable-MatrixLocalAccess.ps1 -GuestAddress $guest -Apply
```

Do not reuse an OVA from a different lab or accept an unverified replacement SSH host key. No router forwarding, public administration, downloader, or indexers are installed or needed. Root folders are configured; renaming is left off. Do not use metadata or setup from public screenshots to infer private account state.

## Next checkpoint

Add a dedicated **250 GiB dynamically allocated VDI**, outside synced folders. Do not expand or format the Ubuntu boot disk to add media storage. The live root filesystem had only 9.4 GiB free across both media folders. Host capacity was checked; the new media disk has **not** been created, attached, or migrated. Verify permanent mounting, Plex read-only access, organizer access, and playback after reboot before importing the library. Back up app configuration and media separately; test a restore.

[Architecture and boundaries](architecture.md) · [Pitfalls, workarounds and rollback](docs/windows-only-access.md) · [Changelog](CHANGELOG.md) · [Archived sources](releases/)
