# Media project versioning

The portfolio default branch is `master`. Keep the working copy under each project root. Commit and push the changed source and that project's `VERSION` together. In the Doom userscript, update `@version` to match. The GitHub workflow copies only an explicit list of source files into `releases/vMAJOR.MINOR.PATCH/`, records SHA-256 checksums, and commits new snapshots back to the default branch. Git history retains prior working copies as well.

Snapshots are immutable by automation: a repeated version with different bytes is rejected, an unchanged snapshot is a no-op, and a protected branch is not bypassed. GitHub's built-in token is used; no personal token is required. If a concurrent push blocks the archive commit, rerun the workflow. To preserve every release, check that each version is archived before pushing another version bump.

**Local fallback** from the repository root: `python3 scripts/archive-media-versions.py --stage`, review what was staged, then commit and push normally. Do not stage credentials, .env files, snapshots of VMs, private links, Plex databases, or media.

For public-safe code/diagram review, use a project-only export or a sanitized repository with GitDiagram or Gitingest. Never send the full repository, lab evidence, or private source to a third-party tool without reviewing the scope.

## Tampermonkey release channel

Only [the stable raw URL](https://raw.githubusercontent.com/kmorton23/Tech_Portfolio/master/Doom-Watchlist/dist/doom-watchlist.user.js) is used for updates. GitHub Actions checks script syntax with Node, requires the same userscript name, namespace and update URLs, and publishes the exact archived bytes to `Doom-Watchlist/dist/`. The working source is `Doom-Watchlist/doom-watchlist.user.js`, not `dist/`. Change `VERSION` and `@version` in the same commit. Review any permissions or provider-domain changes before merging. Neither VM code nor userscript code is executed in a release job.

If an update is bad, restore the known-good behavior in the working source, bump to a **higher** patch version in both places, and publish again. Don't edit existing release snapshots or try to push a lower version to stable. Saved links and watch marks are browser-local and never sent to GitHub.

### Optional: preload an approved link snapshot

Keep exported packs outside the repository. The [release helper](../scripts/prepare-doom-link-release.mjs) validates a Doom Watchlist link pack and previews the count without writing files. With Node.js installed, run from the repository root (replace the path and version for your release):

```sh
node scripts/prepare-doom-link-release.mjs /path/to/doom-watchlist-links.json --version 1.5.4
```

Inspect the pack and confirm its URLs are meant for the public release. Then run the same command with `--apply --approve-public-links` to prepare the source and `VERSION`. It strips URL queries and fragments and does not copy watch progress. Existing user-saved links take priority over the bundled defaults. Titles without a link need no placeholder; they can be added later.

Review the diff, update the changelog, and commit the source and `VERSION` together. Don't commit the raw export. GitHub Actions publishes the validated stable build after the push; then choose **Check for userscript updates** in Tampermonkey. The helper never pushes or uploads anything itself.
