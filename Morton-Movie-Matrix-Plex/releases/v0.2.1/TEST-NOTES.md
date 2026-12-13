# v0.2.1 Preview validation
- All four PowerShell scripts parsed with PowerShell 7. Bash guest scripts passed syntax checks.
- xorriso build exercised with a small ISO boot-catalog fixture and space-containing paths: verified the autoinstall boot entry, payload, updated MD5 manifest, and BIOS and UEFI boot catalog entries. This used Linux-hosted xorriso for the fixture, not the actual Windows binary or a live Ubuntu boot.
- Mocked PowerShell Windows entry point: ISO preview completed with xorriso and without touching a VM or calling WSL. Mocked SSH preview rejected a mismatched hostname and transferred nothing; the apply mock checked loopback-only SCP, guest verification, and organizer provisioning arguments.
- Windows PowerShell 5.1, native MSYS2 path conversion with Windows xorriso, a live Windows VirtualBox installation/import, actual SSH, Plex claim/playback, and LAN clients still need live validation.
