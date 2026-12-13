# Morton Movie Matrix architecture

```mermaid
flowchart LR
  subgraph win["Windows host"]
    B["Browser (127.0.0.1)"]
    V["VirtualBox per-VM NAT, persistent host-loopback rules"]
    A["PowerShell + SSH key (maintenance only)"]
  end
  subgraph vm["Ubuntu guest"]
    P["systemd socket proxies on guest IPv4"]
    L["Docker app listeners on guest loopback"]
    X["Plex"]
    R["Radarr"]
    S["Sonarr"]
    M[("Media folders; dedicated disk planned")]
  end
  B -->|"32401 / 7878 / 8989"| V
  A -->|"2222"| V
  V -->|"32401 / 17878 / 18989"| P
  V -->|"22"| H["Guest sshd"]
  P -->|"32400 / 7878 / 8989"| L
  L --> X
  L --> R
  L --> S
  M -->|"read-only mount"| X
  R -->|"movies"| M
  S -->|"TV"| M
```

- The VM is on its own private per-VM NAT. The host-side rule binds to `127.0.0.1`, not every Windows interface. The proxies bind only to the verified guest IPv4. If that IP changes, review the guest socket and forwarding rule destinations together. Do not switch to bridged networking as a shortcut.
- Docker and the configured socket units start in Ubuntu. Container policy is `unless-stopped`: a deliberate container stop should not be treated as a reboot failure. The running Windows host and powered-on VM are still required; Windows startup of the VM itself was not automated.
- This is single-host access, not a home VLAN or enterprise isolation. NAT limits inbound reachability; it does not prevent Ubuntu from initiating outbound connections. Plex Remote Access and Relay should be checked separately and kept off for this local-only design. No remote playback or Plex account network settings were independently validated.
- Future rack design: dedicated media storage, trusted home clients allowed only to Plex, separate admin access for organizers, and default-deny between personal and business networks. Verify allowed and blocked paths independently before calling that segmentation complete.
