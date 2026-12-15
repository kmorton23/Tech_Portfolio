# Proposed remote-access architecture
**Planning view; no deployed-state assertion.**

```mermaid
flowchart TD
  C["Approved external client"] --> T["Tailscale identity and policy"]
  T --> R["Linux subnet router"]
  R --> F["Management firewall boundary"]
  F --> P["Proxmox management"]
  F --> K["Explicitly allowed lab service"]
  R --> A["Route and access audit evidence"]
```

## Decisions
Use a narrowly scoped management route rather than advertising every local network. Route approval and access policy are separate controls. Review IP forwarding and firewall behavior on the selected router before changing anything. An approved route must not implicitly authorize all users or every service.

Proxmox, Kali, and network-device administration are candidate targets; each needs a named identity, protocol/port, and independent access decision. Avoid public forwarding of management interfaces. Do not publish real subnet values or node identities.

## Open design questions
Confirm current host OS, router placement, overlapping subnets, DNS behavior, return path, identity provider, device lifecycle, service permissions, and whether a dedicated router is appropriate. Record decisions after inspecting the actual lab.
