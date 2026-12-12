# Morton Movie Matrix (Plex): architecture

```mermaid
flowchart LR
  W["Windows browser"] -->|"SSH tunnel | host loopback"| G["Ubuntu VM | VirtualBox NAT"]
  G --> P["Plex | container"]
  P -->|"Read only"| M["Personal movie and TV library"]
  R["Radarr | optional"] --> M
  S["Sonarr | optional"] --> M
  G -. "Future migration" .-> V["Home media VLAN | firewall enforced"]
  B["Separate business infrastructure"] -. "No route by policy" .- V
```

The lab publishes only a host-loopback SSH port. Plex and organizer interfaces bind to guest loopback and are reached via SSH. The VLAN shown is a future design, not evidence that VirtualBox NAT blocks guest egress.
