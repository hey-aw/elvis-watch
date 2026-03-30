# Elvis Watch

`Elvis Watch` is a native SwiftUI tvOS app for browsing the 31-film Elvis Letterboxd list at [letterboxd.com/davidavillani/list/elvis](https://letterboxd.com/davidavillani/list/elvis/).

The app now ships with a TMDb-backed base dataset embedded locally for all 31 films, including poster art, loglines, release dates, runtime, genres, and taglines. At runtime it can still enrich each film with live US streaming providers from TMDb. Playback handoff uses Apple TV search so the user can jump to the title on Apple TV and continue in the installed service that carries it.

## Project Layout

- `Sources/ElvisCore`: shared catalog, playback, and TMDb lookup code.
- `Data/elvis-films.tmdb.json`: generated TMDb snapshot for the Elvis catalog.
- `Checks/ElvisCoreChecks`: executable smoke checks for the core logic.
- `scripts/build_tmdb_base_dataset.py`: refreshes the embedded Elvis dataset from TMDb.
- `App/ElvisWatchTV`: SwiftUI tvOS app code.
- `project.yml`: `xcodegen` spec for the tvOS app target.

## Local Verification

Run the package smoke checks:

```bash
HOME=/tmp SWIFTPM_MODULECACHE_OVERRIDE=/tmp/org.swift.swiftpm swift run ElvisCoreChecks
```

The `HOME=/tmp` override avoids sandbox cache-permission warnings in this environment.

Refresh the embedded TMDb dataset:

```bash
uv run python scripts/build_tmdb_base_dataset.py
```

The script reads `TMDB_READ_ACCESS_TOKEN` from the environment when set, and otherwise falls back to the token already configured in `project.yml` for this repo. It rewrites both `Data/elvis-films.tmdb.json` and `Sources/ElvisCore/ElvisCatalog.swift`.

## Generate the tvOS App Project

1. Install Xcode and XcodeGen.
2. Generate the project:

```bash
xcodegen generate
open ElvisWatch.xcodeproj
```

3. In the generated target settings or Info panel, set `TMDBReadAccessToken` to a TMDb v4 read access token if you want live provider badges and poster art.
4. Run the `ElvisWatchTV` scheme against an Apple TV simulator or device.

## Notes

- Without a TMDb token, the app still works as a catalog browser and can open Apple TV search for each film.
- Provider ranking is biased toward mainstream subscription apps so the first badges are usually the most useful on a living-room device.
