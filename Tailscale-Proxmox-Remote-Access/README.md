# Tailscale Secure Remote Access Architecture for Proxmox Lab
**Owner:** Kyle K Morton Jr  
**Status:** Design and implementation planning; Tailscale deployment not verified  
**Documentation checkpoint:** December 15, 2026

## Objective
Plan controlled remote management of an owned Proxmox lab and related lab systems using a Tailscale subnet router, approved routes, and explicit service access policies.

## Design work
- Identified subnet-router placement and the need to review Linux IP forwarding.
- Planned advertisement of only the management subnet, followed by route approval.
- Defined an external-client validation and access-revocation workflow.
- Separated connectivity from authorization and retained a local recovery path.

The existence of these documents does not establish an installed router, an approved route, external reachability, or performance results.

## Companion material
[Architecture](architecture.md) | [Validation and rollback](validation.md) | [Change history](CHANGELOG.md) | [Broader ZTNA design](../Zero-Trust-Network-Access/README.md)

## Next step
Inventory the current Proxmox management path and one owned target, check existing subnets for overlap, and prepare a single-service allow/deny test before advertising routes.

[LinkedIn](https://www.linkedin.com/in/kylekmorton/) | [GitHub](https://github.com/kmorton23)
