# Deployment v3.2 — NAT verification and legacy VM fallback

Observed v3.1 run: step 05/11 completed; step 06/11 created Quickstart with network 10.0.2.0/24, gateway 10.0.2.1, DHCP Server: Yes, IPv6: No. The native list command returned 0. The script rejected the DHCP label because its regex only accepted DHCP or DHCP Enabled. The listing also omitted Enabled. No appliance import was reached.

Changes: accept DHCP Server; reject explicit disabled status; explicitly enable a validated existing network after conflict checks. Graceful ACPI remains first choice, then a 30-second guest recovery window. Legacy allowlisted VMs may be saved if still running; optional hard power-off is disabled by default and can lose data. CS3 VMs do not use these fallbacks. Wazuh is untouched. Return nonzero on caught failure. Startup defaults off so the host can be disconnected before vulnerable guests boot.

Validation: source changes prepared against archived v3.1; Windows/VirtualBox runtime verification pending. Saved legacy state is not an orderly guest shutdown; resume it to recover work.
