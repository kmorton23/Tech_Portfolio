# Deployment v3.0 runtime result and v3.1 recovery revision

- Initial portfolio published: commit `8ef500d` on master; 18 files. Local and remote hashes matched in the supplied console log.
- Deployment attempt on December 6, 2026: step 05/11 stopped at a graceful ACPI shutdown timeout for Kali-Trusted CS. Last completed step 04/11. Guest remained running after 180 seconds; last native status query returned 0. No forced shutdown or deletion occurred. NAT configuration and import were not reached.
- Root cause of guest nonresponse is not established. A successful native status query does not prove shutdown success.
- v3.1 retains the initial ACPI request and adds a 300-second guest-OS shutdown recovery window. It continues only after verifying poweroff; otherwise it stops. No forced shutdown, credentials or saved-state fallback. Manual guest interaction may be necessary. Other deployment logic is unchanged.
- v3.1 runtime verification pending. v3.0 remains archived unchanged. This is a static revision, not a tested VirtualBox release.
