# Morton Movie Matrix changelog

## v0.2.2 — Windows-only access without a persistent tunnel

- Captured the verified deployment milestone, project intent, pitfalls, workarounds, troubleshooting and rollback.
- Added a preview/apply PowerShell wrapper and native Ubuntu systemd socket-proxy installer. Plex, Radarr, and Sonarr keep their guest-loopback Docker bindings; VirtualBox supplies persistent Windows-loopback endpoints.
- Preserved Forms authentication and existing roots. Downloads, indexers, automatic renames, LAN/public access, and storage migration are out of scope.
- Distinguished the live procedures already tested from the published wrapper and the next media storage checkpoint.

## v0.2.1 — No-WSL preview

- Replaced the host WSL dependency with stock VirtualBox ISO/OVA mode and an optional Windows-native xorriso route for unattended ISO creation.
- Added the OVA import, guest provisioning and first-boot checks. Archived the original preview text and scripts unchanged alongside a version marker and checksums.

## v0.2.0 — Earlier preview (historical, superseded)

- Explored unattended ISO remastering with WSL. Rejected because Ubuntu belongs inside the guest only; do not use this route.

## v0.1.0 — Original framework

- Added the standalone appliance importer, local Docker stack, segmentation diagram, and version archive automation.
