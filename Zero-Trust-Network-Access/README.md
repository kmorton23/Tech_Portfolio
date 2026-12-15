# Zero Trust Network Access (ZTNA) Architecture
**Owner:** Kyle K Morton Jr  
**Status:** Architecture and development in progress  
**Documentation checkpoint:** December 15, 2026

## Problem and approach
Design private remote administration for an owned lab with explicit identities, least-privilege permissions, encrypted connectivity, and network segmentation. Avoid broadly exposing management services or treating network membership as sufficient authorization.

## Work captured
- Defined identity-based access and management boundaries.
- Developed encrypted mesh/tunnel and routing requirements.
- Planned segmentation and documented the remote administration approach.
- Connected the design to existing Linux, virtualization, and Wazuh lab work.

These are design deliverables. This public entry does not establish a fully deployed or tested Zero Trust system.

## Scope and components
Owned lab systems only. The companion [Tailscale/Proxmox project](../Tailscale-Proxmox-Remote-Access/README.md) is a proposed implementation path. Wazuh monitoring exists as a separate lab; ingestion of this design's access logs is not yet verified.

## Documentation
- [Architecture and decisions](architecture.md)
- [Validation and recovery plan](validation.md)
- [Change history](CHANGELOG.md)

## Outcomes and next checkpoint
A documented architecture for least-privilege remote administration. Next: inventory one management service, define one allowed identity and one denied identity, implement a narrow test policy, and retain sanitized allow/deny/revocation evidence before claiming deployment.

## Portfolio
[LinkedIn](https://www.linkedin.com/in/kylekmorton/) | [GitHub](https://github.com/kmorton23)
