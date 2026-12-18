# FrontPages

A small macOS menu bar app that downloads today's newspaper front pages as images, so macOS can use them as a Screen Saver slideshow.

- Lives in the menu bar (FrontPages icon); no Dock icon.
- Downloads each selected paper's current cover once a day, at a time you choose (default 8:00 AM), into `~/Pictures/FrontPages/`, with a few retries later that day for covers that weren't published yet.
- Ships with 30 major US papers enabled and a catalog of 220 papers worldwide to pick from (North America 108, Latin America 29, Europe 60, Middle East 6, Africa 5, Asia 9, Oceania 3).
- Browse papers by **region**, **country**, **city** or **political leaning**, then tick the ones you want. Selections from all four views combine.
- Keeps the folder to the current day's covers only (see [Daily cleanup](#daily-cleanup)).
- Missing a paper you'd like to see? [Open a GitHub issue](https://github.com/Manzanita26/FrontPages/issues/new) to request it.

## Image source and copyright

Cover images come from the [Freedom Forum "Today's Front Pages"](https://frontpages.freedomforum.org/) collection and from [Kiosko.net](https://en.kiosko.net/), which provides additional papers and acts as a backup for papers available on both sites. They are meant for **personal use**. Each front page is the copyrighted work of its publisher; this project does not claim any rights to them and you should not redistribute them. This project is not affiliated with or endorsed by the Freedom Forum or Kiosko.net.

The app is polite: one request per paper per day, with a descriptive User-Agent.

## Build and run

Requires macOS 14+ and the Xcode Command Line Tools (full Xcode is not needed).

```sh
./scripts/build-app.sh        # produces build/FrontPages.app (ad-hoc signed)
open build/FrontPages.app
```

On first run the app creates `~/Pictures/FrontPages/` and `newspapers.json`, then downloads the day's covers.

Files in the folder:

| File | What |
|---|---|
| `newspapers.json` | Your enabled papers and daily download time. Saved immediately on every change. |
| `<paper_id>_<YYYY-MM-DD>.jpg` | A downloaded cover, e.g. `ny_nyt_2026-10-16.jpg`. |

### Menu

Download Now · Open FrontPages Folder · Settings… · Quit

### Settings

- **Newspapers**: four browse modes feed the same checklist. Search finds a paper across all of them.
- **General**:
  - **Launch FrontPages at login** is off by default. It uses `SMAppService`, and nothing is installed (no LaunchAgent file) until you switch it on.
  - **Download daily at** sets the time (default 8:00 AM, stored in `newspapers.json`). There is no polling: the app arms a single timer for the next moment that matters. If the app is launched after that time and hasn't run today, it does one catch-up download; if the Mac was asleep at the scheduled time, it does one after wake. The schedule only runs while FrontPages is running, which is what the login toggle is for. *Download Now* counts as today's run.
  - **Retries**: if some covers weren't published yet when the download ran, it tries again 1 hour later, then 2 hours after that, then 3 hours after that (at most 3 retries a day, never past midnight). Only papers still missing today's cover are fetched again.

If today's cover isn't published yet, the app falls back to yesterday's (then the day before) so the screensaver always has something, and a retry replaces it once today's cover appears.

### Choosing the download time

Covers are published in one batch. Checking the `Last-Modified` header of the cover images for all papers over five days (Oct 23-27, 2026):

- About 94% of covers were stamped **10:00 UTC** (6:00 AM Eastern, 5:00 AM Central, 3:00 AM Pacific).
- Most of the rest appeared by 11:00-13:00 UTC. The slowest regulars were The Seattle Times (~13:06 UTC, about 9:06 AM Eastern) and some Mexican and Russian papers (11:49-13:36 UTC). Rare outliers came as late as 14:51 UTC.
- None of the next day's covers existed at 05:23 UTC, so early-morning runs fall back to yesterday.

So **8:00 AM** local time is a good default for US users: it is after the main batch everywhere in the continental US, and the retries pick up the stragglers. Users in Europe or Asia are in the "too early" zone at 8:00 AM local (before 10:00 UTC) and should pick a later time, such as midday. The time picker is in Settings. Three papers in the catalog were checked for activity: The Hill publishes a cover roughly weekly (Wednesdays), so it will often show as "waiting"; the Las Vegas Review-Journal and Luxemburger Wort had stopped publishing and were dropped from the catalog.

### Daily cleanup

**The folder is cleared daily.** After each download, every cover in `~/Pictures/FrontPages` that isn't from this run is deleted, so the folder holds only the current day's covers. **Copy any covers you want to keep into another folder.**

Safeguards:

- If a run gets **no** covers at all (offline, site down), nothing is deleted.
- If an individual paper fails, its previous image is kept until it succeeds.
- Only `.jpg` files named `<paper_id>_<YYYY-MM-DD>.jpg` for a paper ID the app knows are ever deleted. Your own images and any other files in the folder are never touched.

## Political leaning methodology

Papers can be browsed by political leaning (Liberal, Centrist, Conservative, Unrated). The tags are deliberately simple and are **not our opinion**. They come from one outside source, [AllSides](https://www.allsides.com/media-bias/ratings), and nothing is filled in from memory or editorial judgment.

Political leaning ratings from AllSides (allsides.com), used under CC BY-NC 4.0.

| AllSides label | Our tag |
|---|---|
| Left, Lean Left | **Liberal** |
| Center | **Centrist** |
| Lean Right, Right | **Conservative** |

- **A paper is tagged only if AllSides rated that exact outlet.** A sister paper, another edition or a website brand does not count.
- **Unrated means AllSides has no rating for that exact outlet.** It does not mean the paper is neutral. State media (China Daily, People's Daily, Moskovskaya Pravda) are deliberately left Unrated because left/right labels do not fit them.
- **Ratings are AllSides' judgments and may be disputed.** AllSides says for most of its ratings that it has "low or initial confidence". A rating describes an outlet's online news coverage, not a particular front page, and FrontPages does not second-guess it.
- **Evidence is stored with the data.** For every tagged paper, `Sources/FrontPagesCore/LeaningData.swift` records the rating text as AllSides states it, the page URL, and the date it was checked. A paper's tag is derived from that record, so a tag cannot exist without its evidence. In Settings the rating is shown next to each paper, for example "Liberal (AllSides: Lean Left)".
- **Last verified: October 28, 2026.** Of the 220 papers in the catalog, **22 are Liberal, 52 are Centrist, 5 are Conservative and 141 are Unrated**. AllSides updates ratings over time, so tags can go stale.
- **Contribute a correction** by [opening a GitHub issue](https://github.com/Manzanita26/FrontPages/issues/new) with the paper's ID (from `Catalog.swift`), the link to the AllSides page for that exact outlet, and what the page currently says.

## Use as a Screen Saver

1. Run FrontPages at least once so the folder has images.
2. **System Settings › Screen Saver**.
3. Choose a slideshow style (e.g. *Shifting Tiles*, *Collage*, *Classic*…).
4. Under **Source**, pick **Choose Folder…** and select `Pictures › FrontPages`.

Apple's guide: [Use a screen saver on Mac](https://support.apple.com/guide/mac-help/use-a-screen-saver-mchl4b68853d/mac).

## Development

```sh
swift build
swift run fp-selftest            # schedule/retry/cleanup checks + live download/fallback checks (--offline to skip network)
swift run fp-cli --folder /tmp/fp-test [--ids ny_nyt,wsj]   # headless download + cleanup into any folder
```

Layout: `Sources/FrontPagesCore` (catalog, config, downloader, cleanup, daily job), `Sources/FrontPages` (SwiftUI app), `fp-cli`, `fp-selftest`.

Notes:
- The SwiftUI `@State` macro needs Xcode's plugin, so window state lives in the `@Observable` model instead. Tests are a plain executable because XCTest/Swift Testing also need full Xcode. If you open the package in Xcode these can be normalised.
- The CDN returns **403** (not 404) for covers that don't exist yet; any non-200 counts as a miss.
- **The catalog is a first pass.** IDs come from the site's sitemap and were verified against the image CDN, but a paper can be renamed or dropped. Leaning tags are documented in [Political leaning methodology](#political-leaning-methodology).

## Packaging for others (later)

1. Build a universal release binary and wrap it in the `.app` (extend `scripts/build-app.sh` with `--arch arm64 --arch x86_64`, an icon, and your own bundle identifier).
2. Sign with a *Developer ID Application* certificate and the hardened runtime:
   `codesign --force --options runtime --timestamp -s "Developer ID Application: NAME (TEAMID)" build/FrontPages.app`
3. Make a `.dmg` (`hdiutil create -volname FrontPages -srcfolder build/FrontPages.app -ov FrontPages.dmg`) or a `.pkg` (`pkgbuild --component build/FrontPages.app --install-location /Applications FrontPages.pkg`, then `productsign` with a *Developer ID Installer* certificate).
4. Notarize and staple: `xcrun notarytool submit FrontPages.dmg --keychain-profile PROFILE --wait && xcrun stapler staple FrontPages.dmg`.

Without signing and notarization, other Macs will show a Gatekeeper warning and the login-item toggle may not work reliably.

## Inspiration

Inspired by **Scott Walker** (assistant managing editor of *The Birmingham News*), who in 2007 turned an old newspaper vending machine and a Mac mini into a display streaming daily front pages from the Newseum ([Cult of Mac](https://www.cultofmac.com/news/psycho-hack-mac-mini-becomes-custom-newspaper-vending-machine)).

## License

MIT. See [LICENSE](LICENSE). The license covers this code only, not the newspaper images.
