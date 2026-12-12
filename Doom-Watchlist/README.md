# Doom Watchlist

Portfolio documentation for a Tampermonkey browser-side watch queue covering 34 numbered movies and TV entries in the run-up to *Avengers: Doomsday*.

**[Install or update from GitHub](https://raw.githubusercontent.com/kmorton23/Tech_Portfolio/master/Doom-Watchlist/dist/doom-watchlist.user.js).** Version 1.5.1 is the first GitHub-backed release. The v1.5.0 source is preserved in [the archive](releases/v1.5.0/).

- The picker tracks which titles have a saved link: green for linked, red for missing.
- The queue keeps its 34-entry ordering across changes, with progress stored locally by title.
- For TV seasons, completion is manual after the entire season. An episode ending does not mark the season complete.
- The documentation does not include private saved links, credentials, media files, or streams. Only use services and media you are authorized to access.

## GitHub update lifecycle

```mermaid
flowchart LR
  A["Edit source on GitHub"] --> B["Bump VERSION and @version"]
  B --> C["Commit or merge to master"]
  C --> D["Actions: validate syntax and metadata"]
  D --> E["Archive version and publish stable .user.js"]
  E --> F["Tampermonkey checks @version"]
  F --> G["Confirm Update on the existing script"]
```

Use the **stable** link above in Tampermonkey, not a version archive or GitHub's code-view page. For an existing installation, accept **Update**, not a separate copy, and leave the existing script installed so its local data stays in place. Keep **Check for updates** enabled. If you want to approve each update yourself, turn off Tampermonkey's global **Automatic installation** setting if enabled. After the one-time switch, edit the versioned source on GitHub, not the installed copy. See the [versioning runbook](../docs/media-versioning.md) for troubleshooting and rollback.

Tampermonkey **Script Tags** organize scripts in your own dashboard. For example, `Media` or `Watchlist` can group this script. They do not link it to social accounts or create Git tags.

## Queue visualization

```mermaid
flowchart TD
  A["Pick a numbered title"] --> B{"Saved link?"}
  B -->|"Yes · green"| C["Open the title"]
  B -->|"No · red"| D["Find an authorized listing"]
  D --> E["Save the correct title or season"]
  E --> C
  C --> F{"Movie or TV?"}
  F -->|"Movie"| G["Play; advance on completion or manually"]
  F -->|"TV"| H["Watch season; press Finished → Next"]
  G --> I["Record progress and select next title"]
  H --> I
```

## Original viewing order
This is a preparation order, not strict in-universe chronology. Special editions are not automatically matched to the theatrical cuts.

1. X-Men (2000)
2. X2: X-Men United
3. X-Men: The Last Stand
4. X-Men: First Class
5. X-Men: Days of Future Past
6. Fantastic Four (2005)
7. Fantastic Four: Rise of the Silver Surfer
8. Fantastic Four (2015)
9. Black Panther
10. Thor: Ragnarok
11. Avengers: Infinity War
12. Ant-Man and the Wasp
13. Avengers: Endgame
14. Endgame Encore
15. Loki, Season 1 (TV)
16. Loki, Season 2 (TV)
17. WandaVision (TV)
18. Doctor Strange in the Multiverse of Madness
19. Agatha All Along (TV)
20. VisionQuest (TV)
21. The Falcon and the Winter Soldier (TV)
22. Shang-Chi and the Legend of the Ten Rings
23. Spider-Man: No Way Home
24. Spider-Man: Brand New Day (credits/bonus edition)
25. Thor: Love and Thunder
26. Black Panther: Wakanda Forever
27. Ant-Man and the Wasp: Quantumania
28. The Marvels
29. Deadpool & Wolverine
30. Captain America: Brave New World
31. Black Widow
32. Thunderbolts*
33. The Fantastic Four: First Steps
34. Avengers: Doomsday
