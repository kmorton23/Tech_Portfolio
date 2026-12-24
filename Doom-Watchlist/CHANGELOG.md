## 1.5.5 — Resource usage

- Stop periodic player discovery while the tab is hidden; retain ended-event queue advancement for an already discovered movie.
- Check visible pages every five seconds instead of every second; reuse connected movie players rather than repeatedly scanning iframe trees.
- Clean up timers and the panel observer on page exit, and restore them after back/forward cache navigation.
- Player discovery can take up to five seconds on visible pages. A player created while hidden is discovered when the tab becomes visible.

# Doom Watchlist changelog

**Current published version: 1.5.4.** Versions 1.0.0–1.4.0 are a retrospective from the original script headers and development notes, not backdated GitHub releases. GitHub source snapshots are linked where available.

## 1.5.4 · 2026-12-19 · Restore Iron Man and Ten Rings connections

- Added Thor: The Dark World (2013) immediately before Thor: Ragnarok, as part of the expanded 39-entry queue.
- Added Iron Man (2008), Iron Man 2 (2010), Iron Man 3 (2013), and the Marvel One-Shot All Hail the King (2014), in that order before Black Panther. The short is matched manually to avoid substituting an unrelated title.
- Kept all existing title IDs, storage keys, saved links, watched marks, and active-title tracking intact. New titles use IDs 35–39 while visible numbers follow viewing position.
- Updated picker and status numbering to match the revised order.
- [Archived source and checksum](releases/v1.5.4/)

## 1.5.3 · 2026-12-12 · Version alignment

- Bumped the installed userscript and GitHub release together so Tampermonkey can detect an update from 1.5.2.
- Keeps link-pack import/export, saved links, watch progress, and update URLs unchanged. No new browser link snapshot is bundled.
- [Archived source and checksum](releases/v1.5.3/)

## 1.5.2 · 2026-12-12 · Portable link packs

- Added **Share links** with export and import for movie and season links. Nothing is uploaded by the script.
- Import validates the pack, adds only missing provider links, and keeps existing watch progress separate.
- Exports omit account state and URL queries/fragments. Ad-blocker behavior is unchanged.
- [Sharing instructions](README.md#share-or-move-saved-links) · [Archived source and checksum](releases/v1.5.2/)

## 1.5.1 · 2026-12-12 · GitHub-backed updates

- Added stable GitHub `@updateURL` and `@downloadURL` settings. The update changed release metadata, not watchlist behavior or browser permissions.
- Added the publish step: a version bump on `master` triggers syntax and metadata checks, an immutable source snapshot and checksum, and a commit publishing the stable `.user.js`. The script name, namespace, and local storage key stayed the same.
- Verified the stable download against its archive checksum. The maintainer confirmed the first real Tampermonkey update from 1.5.0 to 1.5.1 in Chrome.
- [Archived source and checksum](releases/v1.5.1/) · [Update and rollback instructions](README.md#github-update-lifecycle)

## 1.5.0 · 2026-12-11 · Restore the complete order

- Restored all 34 original entries, including *Loki* seasons 1–2, *WandaVision*, *Agatha All Along*, *VisionQuest*, and *The Falcon and the Winter Soldier*.
- Marked series with `[TV]`, added manual season-link saving, and stopped a single episode ending from advancing the whole queue. Use **Finished → Next** after the season.
- Migrated active queue tracking from list positions to title IDs so adding the missing entries did not shift saved progress.
- [Archived source and checksum](releases/v1.5.0/)

## 1.4.0 · 2026-12-11 · Link coverage at a glance

- Replaced the browser-native title dropdown with a scrollable picker so title colors render consistently. Green means a link from any supported provider; red means no link. Text labels make the state readable without color.
- Refreshes the title color immediately after **Save link**.

## 1.3.1 · 2026-12-11 · Return to YesMovies from any provider

- Added **Find on YesMovies** to the panel on all supported sites. It opens a saved link first or goes to YesMovies to scan for a unique match. Ambiguous titles stay manual.

## 1.3.0 · 2026-12-11 · HydraFlix support

- Added **Find on HydraFlix**, provider-specific saved links, and a free-source fallback before Prime Video. Unique matching could open the right title; the user retained control of embedded players and server selection.
- Verified catalog search for example titles. Live playback across mirrors was not established.

## 1.2.0 · 2026-12-11 · Prime Video fallback

- Added **Find on Prime**, Prime title search, and separately stored Prime links without overwriting YesMovies links or watched marks.
- Left sign-in, playback, rentals, and purchases under the user’s control. Verified queue behavior with simulated pages, not a signed-in Prime account.

## 1.1.1 · 2026-12-11 · Panel startup fix

- Rendered the panel before waiting on Tampermonkey’s tab-storage callback, added **Open Doom List** as a menu entry, and made the relevant YesMovies subdomains explicit.
- Troubleshooting result: enabling Chrome’s **Allow User Scripts** was the step that made the panel appear for the maintainer. That browser setting was separate from the code fix.

## 1.1.0 · 2026-12-11 · Movies-only queue

- Added **Scan catalog** and **Start / Resume**, searched for usable title links, reused saved links, and attempted to advance when the current player reported completion. Kept **Finished → Next** and **Skip** as manual controls.
- Temporarily filtered to movies while preserving the original numbers; 1.5.0 restored the TV entries. Automatic advance was tested against a simulated player, not verified across live sites.

## 1.0.4 · 2026-12-04 · Clean panel startup

- Consolidated the panel code into a single replacement script after troubleshooting found mixed versions pasted together. Removed competing panel instances and kept the Tampermonkey menu entry and local progress.

## 1.0.3 · 2026-12-04 · Panel visibility

- Moved the panel into the browser’s top display layer after it briefly appeared and disappeared. Added visibility recovery and stopped automatically focusing the search field on open.

## 1.0.2 · 2026-12-04 · Menu shortcut and panel recovery

- Added **Open Doom List** to Tampermonkey’s menu and restored the panel if the page removed it. Included both supplied X-Men links.

## 1.0.1 · 2026-12-04 · Paste-in installation

- Delivered a complete paste-in script when the original download was difficult to open. Kept the local watchlist, editable links, and watched progress.

## 1.0.0 · 2026-12-04 · Initial local watchlist

- Started as a YesMovies-only Tampermonkey panel for the 34-title order, with local filtering, editable saved links, watched checkboxes, and backup import/export. It was a link organizer, not yet the playback queue or GitHub update pipeline.
