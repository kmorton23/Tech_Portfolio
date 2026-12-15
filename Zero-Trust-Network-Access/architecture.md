# Architecture and trust boundaries
**Design only; not a deployment diagram.**

```mermaid
flowchart TD
  U["Admin identity and device"] --> I["Identity and device checks"]
  I --> P["Least-privilege access policy"]
  P --> M["Private management service"]
  P --> D["Deny unapproved paths"]
  M --> L["Audit evidence"]
  D --> L
```

| Decision | Reason | Validation still needed |
|---|---|---|
| Authenticate identities and authorize individual services | Reduce broad network trust | Allowed and denied identity tests |
| Separate management from workload/guest traffic | Limit lateral movement | Explicit cross-zone allow/deny results |
| Use encrypted private connectivity | Protect administration in transit | Verify active transport and service bindings |
| Retain audit records | Explain access decisions and investigate failures | Correlate identity, resource, time, and result |
| Test revocation | Remove access when no longer needed | Confirm an existing identity loses reachability |

## Dependencies and limitations
Identity provider, overlay service, endpoint state, DNS, routing, and firewall policies each affect access. Private connectivity alone is not proof of Zero Trust. Vendor identity controls and resource authorization must be checked separately. No uptime, latency, or complete attack-surface reduction claims are established by these documents.

## Public evidence boundary
Keep real addressing, device names, enrollment tokens, private keys, account identifiers, and raw endpoint logs outside this public repository. Publish synthetic diagrams and redacted results only.
