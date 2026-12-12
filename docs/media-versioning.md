# Media project versioning

The portfolio default branch is `master`. Keep the working copy under each project root. Commit and push the changed source and that project's `VERSION` together. In the Doom userscript, update `@version` to match. The GitHub workflow copies only an explicit list of source files into `releases/vMAJOR.MINOR.PATCH/`, records SHA-256 checksums, and commits new snapshots back to the default branch. Git history retains prior working copies as well.

Snapshots are immutable by automation: a repeated version with different bytes is rejected, an unchanged snapshot is a no-op, and a protected branch is not bypassed. GitHub's built-in token is used; no personal token is required. If a concurrent push blocks the archive commit, rerun the workflow. To preserve every release, check that each version is archived before pushing another version bump.

**Local fallback** from the repository root: `python3 scripts/archive-media-versions.py --stage`, review what was staged, then commit and push normally. Do not stage credentials, .env files, snapshots of VMs, private links, Plex databases, or media.

For public-safe code/diagram review, use a project-only export or a sanitized repository with GitDiagram or Gitingest. Never send the full repository, lab evidence, or private source to a third-party tool without reviewing the scope.
