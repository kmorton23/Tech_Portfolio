# Deployment version history

Dates reflect the local lab session (December 5, 2026, Eastern time).

| Version | Purpose and change | Validation | Archive status |
|---|---|---|---|
| Project setup | Create project tree, retain ZIP, extract and organize OVA files | User output confirms two OVA appliances and folder creation | Script archived in private project and portable copy provided |
| v1.0 | Initial automated import, NAT configuration, snapshots and logging | No run established | Historical description only; source not included in this package |
| v2.0 | Checkpoints, native error reporting, preflight checks and reuse safeguards | Ran; stopped at 04/10 by design when other guests were running | Historical description and observed failure summary; full source not included |
| v3.0 | Named guest graceful shutdown, timeout, shutdown report, unrelated-VM protection and available RAM check | Authored; runtime validation pending | Full private script archive and portable adaptation included |

## Future revisions

Keep each issued version as a separate immutable script file, e.g. `CS3-Deploy-v3.1.ps1`. Record change reason, observed failure, expected outcome, test evidence and actual result. Do not retroactively overwrite a version associated with a log. Update the logic map only when behavior changes, and archive the corresponding diagram version.
