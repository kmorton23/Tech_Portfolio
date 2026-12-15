# Implementation checkpoints and validation
**Procedure plan, not an execution log. All results remain pending.**

1. Inventory the owned management service, listener, local access path, current routes and firewall policy.
2. Preserve router/network configuration and VM recovery checkpoints. Confirm local console access.
3. Review the current vendor documentation for the selected platform and client versions before implementation.
4. Enroll the chosen router and test client with only the permissions required for this lab.
5. Review Linux forwarding and advertise only the selected management subnet; approve that specific route.
6. Apply narrow identity/service permissions, then test from a separate authorized external network.
7. Test denial to unrelated services and an unapproved identity, then revoke the test client and retest.
8. Capture redacted evidence and verify rollback.

| Check | Expected result | Current evidence |
|---|---|---|
| Approved client to named management service | Reachable with service authentication | Pending |
| Unapproved client | Denied | Pending |
| Unrelated lab subnet/service | Denied | Pending |
| Client revoked | Access removed | Pending |
| Local console after overlay failure | Remains usable | Pending |
| Rollback | Prior routes and management restored | Pending |

## Troubleshooting
Separate overlay connectivity, route advertisement, administrative route approval, access policy, service authentication, Linux forwarding, host firewall, DNS and return-path issues. A successful ping alone does not validate the intended security boundary.

## Rollback
Use the local console to withdraw the test route, restore previous access rules and router configuration, and remove test enrollment. Check both local management and denied paths.

## Evidence format
Record date, software versions, approved scope, expected/actual result, sanitized evidence, detection/mitigation notes, retest, last verified checkpoint, and exact next step. Store raw logs and credentials privately.
