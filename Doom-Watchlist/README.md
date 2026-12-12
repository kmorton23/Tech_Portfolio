# Doom Watchlist

## [Install or update Doom Watchlist](https://raw.githubusercontent.com/kmorton23/Tech_Portfolio/master/Doom-Watchlist/dist/doom-watchlist.user.js)

**Current release: [v1.5.3](releases/v1.5.3/).** Opens the stable `.user.js` download in Tampermonkey. No ZIP, Git clone, or copy and paste needed. This is a browser-side watch queue for the 34-title Doom viewing order.

### First-time setup in Chrome

1. Install [Tampermonkey from the official site](https://www.tampermonkey.net/).
2. On current Chrome, open `chrome://extensions` → **Tampermonkey → Details** and turn on **Allow User Scripts**. [Tampermonkey’s browser-specific setup guide](https://www.tampermonkey.net/faq.php?q=Q209) covers other versions and browsers.
3. Click **Install or update Doom Watchlist** above. Review the Tampermonkey prompt and choose **Install**. If you already have the script, choose **Update** rather than installing a second copy; keep the original entry so your saved links and watched marks stay in place.
4. Open or refresh a supported site to see the **Doom List** panel. If it’s missing, check that both the script and **Allow User Scripts** are enabled. You can also use **Open Doom List** in Tampermonkey’s menu.

### Pop-ups and ad blocking

An ad blocker is separate from the script. The maintainer recommends [Adblock Plus for Chrome](https://adblockplus.org/adblock-plus-chrome) if you’re dealing with intrusive ads or pop-ups. [Standard ad blocking is free](https://help.adblockplus.org/adblock-plus-help-center/do-i-have-to-pay-for-adblock-plus). Donations aren't required, and Premium is an optional upgrade, not a requirement for Doom Watchlist. The script does not install, configure, or require an ad blocker.

### Download versus source code

The install link saves you from browsing the source or pasting it by hand. Tampermonkey still receives the JavaScript because it runs in the browser, so anyone who installs it can inspect it. Minifying it would make it harder to read, not private. This project keeps the installable code readable.

- The picker tracks which titles have a saved link: green for linked, red for missing.
- The queue keeps its 34-entry ordering across changes, with progress stored locally by title.
- For TV seasons, completion is manual after the entire season. An episode ending does not mark the season complete.
- The documentation does not include private saved links, credentials, media files, or streams. Only use services and media you are authorized to access.

See the [changelog](CHANGELOG.md) for the code and feature history from the first local build to the current release.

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

**First update verified (December 12, 2026):** GitHub [published the v1.5.1 build](https://github.com/kmorton23/Tech_Portfolio/commit/adaa3e8aca8a71895e4349e8323319b7b51ada9f), and the maintainer confirmed that Tampermonkey updated successfully from v1.5.0 to v1.5.1. The [v1.5.1 archive](releases/v1.5.1/) includes the released script and its SHA-256 checksum.

1. **Develop:** Edit [the working userscript](doom-watchlist.user.js), not `dist/` or the copy in Tampermonkey. Bump both [`VERSION`](VERSION) and `@version` in the same commit.
2. **Publish:** Push or merge to `master`. [GitHub Actions](../.github/workflows/archive-media-versions.yml) checks syntax and update metadata, preserves the release under `releases/vX.Y.Z/`, and commits the stable `.user.js` to `dist/`. Wait for the publish commit before checking in Tampermonkey.
3. **Update:** Keep **Check for updates** enabled. If an older install needs an **Update URL**, use the stable raw script link at the top of this page. Save, then select **Check for userscript updates** and accept **Update** on the existing entry. Don't uninstall it or install a duplicate. With Tampermonkey's **Automatic installation** off, you can approve updates individually.
4. **Recover:** If a release breaks something, restore the last good code in the working source and publish it as a **higher** patch version. Tampermonkey won't treat a lower version as a new update. See the [versioning runbook](../docs/media-versioning.md) for details.

Tampermonkey **Script Tags** organize scripts in your own dashboard. For example, `Media` or `Watchlist` can group this script. They do not link it to social accounts or create Git tags.

## Share or move saved links

Saved links and watch progress live in Tampermonkey's local userscript storage, not in the GitHub source. A fresh install has only the built-in starter links. To send your saved links to another computer:

1. Update this script to v1.5.2 or newer. On a supported site, open **Doom List → Share links → Export link pack**.
2. Share the downloaded `doom-watchlist-links.json` privately. This is a script-specific export, not Tampermonkey’s full settings backup. It includes supported title and season links, not watch history, accounts, or cookies. Query strings and fragments are stripped.
3. On the other computer, use the stable install link above. On a supported site, open **Doom List → Share links → Import link pack** and select the file. Import fills missing provider links; it does not overwrite existing links, change watched marks, or open any of the imported pages. Ad-blocker setup stays separate.

Links do not grant access to any provider or title. Only share links for media and services you are authorized to use.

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
