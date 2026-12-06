# Deployment workflow and troubleshooting record

## Design intent

1. Verify project files and host capacity.
2. Locate VirtualBox and enumerate registered/running VMs.
3. Request ACPI shutdown only for allowlisted lab guests that are running. Wait for confirmed power-off; stop on timeout or error. Do not force power off.
4. Check other guest NAT assignments, then create or validate the specified NAT network.
5. Import the two appliances into local VirtualBox storage, preserving source appliances.
6. Apply the required VM adapter configuration and verify it.
7. Create baseline snapshots only when a clean import is established; avoid duplicates.
8. Save configuration reports, check available memory, and start the guests if configured.

## Observed incident: CS3 deployment v2.0

**Date:** December 5, 2026 (Eastern time).

**Observed:** Project files, host hardware and VirtualBox discovery completed. VirtualBox version reported as `7.2.6r172322`. At step 04/10, `VBoxManage list runningvms` succeeded (native exit code 0) and listed five prior lab guests. The PowerShell safety condition then threw an exception and stopped before network configuration or import.

**Root cause:** The original guard prohibited deployment when any guest was running. This was an intentional script-level stop, not a failure of the VirtualBox executable.

**Resolution designed:** v3.0 requests graceful shutdown of named lab guests, polls their power state, records shutdown outcomes, preserves unrelated guests, and continues only after the expected shutdowns complete. It does not force power off.

**Resolution verification:** Pending. A successful v3.0 run, adapter verification and guest boot are not yet evidenced.

## Host verification summary

Observed host: 64-bit Windows 11 Home, Intel Core i7-13700K, 16 physical cores, 24 logical processors, 31.79 GiB usable RAM reported, firmware virtualization enabled, 645.01 GiB free storage at the observed run. These exceed the course's stated minimum RAM/storage requirements. Personal identifiers, paths and VM UUIDs are omitted.

## Limits and review items

- ACPI shutdown depends on guest behavior. An unresponsive guest requires manual review.
- VirtualBox machine-readable output fields and flags may vary; runtime compatibility remains unverified.
- Existing imported guests without a verified baseline are intentionally not declared clean automatically.
- A running VM is not proof of successful guest boot, assigned IP address or network reachability.
- NAT is not full isolation. Avoid exposing intentionally vulnerable appliances.
- The portable archive is not a new tested release. It preserves the v3.0 logic with a parameterized root path.
