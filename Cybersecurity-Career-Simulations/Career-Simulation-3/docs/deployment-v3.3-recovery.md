# v3.3 — Empty snapshot list recovery

## Observed v3.2 result (2026-12-06)
- Operator reports manually shutting down each legacy server; automated shutdown remains unvalidated.
- Checkpoints 01–08 passed, including NAT validation, appliance imports and adapter configuration.
- Checkpoint 09 stopped when `snapshot CS3-Kali-CTF list --machinereadable` returned exit 1 and `This machine does not have any snapshots`.
- v3.2 correctly propagated failure exit code 1 to the launcher.

## v3.3 change
Only the exact empty-snapshot response on a snapshot-list command is treated as expected. Other native errors remain fatal. Existing imports without a baseline require explicit operator confirmation that neither guest has booted (`-ConfirmUnbootedImports`); powered-off state and expected configuration location are still checked by the inherited import logic. No existing snapshots are deleted. Auto-start remains disabled. Runtime validation pending.
