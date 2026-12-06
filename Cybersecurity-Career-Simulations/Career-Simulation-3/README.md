# Career Simulation 3 — CTF Lab Deployment and Assessment

## Scope

Authorized educational virtual lab with two course-supplied virtual appliances. This portfolio currently documents PowerShell infrastructure automation and an observed deployment preflight stop. It does not yet document a completed penetration test.

## Architecture

![Proposed NAT network topology](diagrams/cs3-network-topology.svg)

The requested topology is a VirtualBox NAT Network called `Quickstart`, subnet `10.0.2.0/24`, DHCP enabled, with two CTF guests. NAT allows outbound connectivity; it is not an air-gapped network. Keep intentionally vulnerable guests off public networks and avoid bridged adapters and port forwarding. Disconnect the host from the internet during practical testing where feasible.

## Automation

[Deployment v3.0 — portable archive](scripts/CS3-Deploy-v3.0-portable.ps1) is the original v3.0 logic with only the personal project path replaced by a required `-Root` parameter. This is an archival version, not a certified or tested release. It requests graceful shutdown of named existing lab machines by default. Save guest work first, inspect the shutdown allowlist, and understand the configuration before executing. No forced power-off or destructive rollback is implemented.

![Deployment logic map](diagrams/cs3-deployment-v3.0.svg)

- [Editable Mermaid logic map](diagrams/cs3-deployment-v3.0.mmd)
- [Deployment notes and observed failure](docs/deployment-workflow.md)
- [Version history](CHANGELOG.md)
- [Findings register](docs/findings-register.md)

## Validation status

The initial organization script completed and both appliance files were detected. The v2.0 deployment verified the host and VirtualBox, then halted intentionally because other lab guests were running. v3.0 has been authored to address that condition but has not yet been executed or verified. Network attachment, guest boot, administrative access and assessment results remain pending.
