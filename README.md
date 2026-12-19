# Xonotic for iPhone

[Xonotic](https://xonotic.org) 0.8.6 as an iOS app (iOS 15 or later), built with
[xclaude](https://github.com/bmdragos/xclaude). The DarkPlaces engine is compiled into the app with
touch controls added. The game data is the official release, unchanged.

**Status:** the engine's iPhone code paths were tested on Linux (OpenGL ES 2, touch input, a match
with bots), and the GitHub build plays a match in the iPhone simulator. Not yet confirmed on a real iPhone.

## Get an .ipa without a Mac (GitHub)

1. Put this folder in a GitHub repository. The workflow in `.github/workflows/ios.yml` starts on push.
   macOS runners are free for public repositories; private ones use up your included minutes quickly.
2. Download `Xonotic-unsigned-ipa` from the finished run. The run also plays a match in the iPhone
   simulator and saves `simulator.png` and `game.log` as `simulator-run`.
3. Sign and install it with a sideloading tool such as [Sideloadly](https://sideloadly.io), which runs on
   Windows and older Macs. With a free Apple ID the app has to be re-signed every 7 days.
   On the iPhone, turn on Settings > Privacy & Security > Developer Mode.
4. Copy the game data (below).

## Build on a Mac with Claude Code and xclaude

Needs Xcode 16 or later and cmake.

1. Install xclaude as its README describes.
2. Set your own `bundle_id` in `xclaude.toml`.
3. Run `scripts/build-deps.sh` once.
4. Optional: `scripts/fetch-data.sh` puts the game data inside the app (1.2 GB).
5. Open this folder in Claude Code and ask it to build and run the app on your iPhone.

## Game data

Not needed if you ran `scripts/fetch-data.sh` before building. Otherwise:

1. Download [Xonotic 0.8.6](https://xonotic.org/download/) and unzip it.
2. Start the app once. It reports that the data is missing and creates its folder.
3. Copy all `.pk3` files from `Xonotic/data` in the zip to `On My iPhone > Xonotic > data`, with the
   Files app or with Finder/iTunes over USB.

## Controls

| Touch | Action |
|---|---|
| Left side | Move: drag from where your thumb lands |
| Right side | Look |
| FIRE, ALT, JUMP, DUCK, USE | Hold or tap; dragging from them also looks around |
| PREV, NEXT | Change weapon |
| MENU, SCORE, CHAT | Game menu, scoreboard (hold), chat |
| In menus | Tap; KEYS opens the keyboard, BACK goes back |

Settings for the console or `data/config.cfg`:

- `vid_touchscreen_looksensitivity` (3): look speed
- `vid_touchscreen_inset` (0.065): distance of the buttons from the screen edges
- `gl_picmip` (1): texture detail. 0 is sharper and needs much more memory; use 2 if iOS closes the app.

## Limits

- Low graphics preset. The engine's OpenGL ES 2 renderer lacks some desktop effects.
- No map downloads from servers (needs libcurl), so you can only join servers running maps you have.
- No player ID/statistics (needs the d0_blind_id library), and no video recording.

## Layout

- `Sources/DarkPlaces`: the engine at the commit in `UPSTREAM_DARKPLACES` plus `patches/darkplaces-ios.patch`
- `Sources/Xonotic/main.c`: start of the app
- `patches/xclaude-no-codesign.patch`: lets xclaude's bundler build for iPhone without a certificate (GitHub build only)

The engine is GPL-2.0-or-later (`COPYING`).
