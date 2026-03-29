# Elvis Watch

`Elvis Watch` is a native SwiftUI tvOS app for browsing the 31-film Elvis Letterboxd list at [letterboxd.com/davidavillani/list/elvis](https://letterboxd.com/davidavillani/list/elvis/).

The app ships with the catalog embedded locally, then optionally enriches each film with poster art and US streaming providers from TMDb. Playback handoff uses Apple TV search so the user can jump to the title on Apple TV and continue in the installed service that carries it.

## Project Layout

- `Sources/ElvisCore`: shared catalog, playback, and TMDb lookup code.
- `Checks/ElvisCoreChecks`: executable smoke checks for the core logic.
- `App/ElvisWatchTV`: SwiftUI tvOS app code.
- `project.yml`: `xcodegen` spec for the tvOS app target.

## Local Verification

Run the package smoke checks:

```bash
HOME=/tmp SWIFTPM_MODULECACHE_OVERRIDE=/tmp/org.swift.swiftpm swift run ElvisCoreChecks
```

The `HOME=/tmp` override avoids sandbox cache-permission warnings in this environment.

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
