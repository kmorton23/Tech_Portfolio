# Validation, troubleshooting, and recovery
**All tests below are planned; no pass results are asserted.**

## Prerequisites
Owned test service; known-good local administration; configuration backup/snapshot; documented identity, device and resource scope. Keep a local recovery path throughout testing.

| Test | Expected result | Evidence | Status |
|---|---|---|---|
| Approved identity to approved service | Allow only named service | Redacted connection and policy result | Pending |
| Unapproved identity | Deny | Denial and timestamp | Pending |
| Approved identity to unrelated service | Deny | Service-specific result | Pending |
| Identity/device revoked | Access removed, including retest of existing session | Before/after result | Pending |
| Workload to management zone | Deny unless explicitly authorized | Firewall/access result | Pending |
| Monitoring path | Correlatable access event | Redacted event and destination receipt | Pending |
| Configuration rollback | Local administration remains available | Recovery record | Pending |

## Troubleshooting order
Check source device/identity, policy selection, service listener, name resolution, routing, firewall, and then audit ingestion. Record the first failing layer and retest the same case after a change.

## Rollback
Use the retained local console; restore the previous policy/configuration and snapshot if needed. Remove temporary test rules and credentials. Verify local administration and denied paths again.

## Report template
Date; objective; authorized scope; prerequisite checkpoint; expected behavior; actual result; sanitized evidence; change; retest; remaining limitation; next step.
