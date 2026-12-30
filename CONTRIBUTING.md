# Contributing to Pocket Pet

Thanks for taking the time to contribute! Pocket Pet is a small pixel pet for the Mac desktop, and contributions of all
sizes are welcome: bug reports, fixes, new pets and outfits, pixel art, docs and features.

## Before you start

- Check [open issues](../../issues) and [pull requests](../../pulls) to avoid duplicating work.
- For anything beyond a small fix, open an issue first to discuss the change. It saves everyone time if the approach
  needs adjusting.
- By contributing, you agree to follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## Development setup

You need a Mac with macOS 13 or newer and Apple's command line tools (`xcode-select --install`). No Xcode project, no
dependencies.

```bash
git clone https://github.com/d1v4nchik/Pocket-Pet.git
cd Pocket-Pet
./build.sh && open "Pocket Pet.app"
```

## Project layout

| File | Purpose |
|---|---|
| `main.swift` | Entry point and the debug render commands |
| `World.swift` | The app: senses (typing, videos, music, fullscreen), settings, menus, calendar, the bell |
| `Pet.swift` | The pet's brain, movement, physics and mouse handling |
| `Pets.swift` | Species and pixel art for every pet and outfit |
| `Countdown.swift` | New Year's Eve: the countdown, party blowers and confetti |
| `Cozy.swift` | Movie nights in winter: every pet under a blanket with cocoa |
| `Art.swift` / `ItemArt.swift` | The pixel canvas, palette, font; snacks, toys and icons |
| `UI.swift` / `Cards.swift` | The menu and the cards by the pet (calendar, music, bell) |
| `Seasons.swift` | The year's schedule: which seasons and holidays are on today |
| `Look.swift` | What a seasonal look is made of (colors, font, pixel art), and how the menu, the cards and the settings window wear it |
| `Winter.swift` | The winter look: snow, icicles, icy colors |
| `FocusWidget.swift`, `FocusGlance.swift` | The Mac widget (an extension inside the app), and what the app tells it |
| `Music.swift` | Spotify, Apple Music and other players |
| `Notifications.swift` | The notification bell (browser tabs and banners) |
| `Google.swift`, `ICSCalendar.swift`, `MacCalendar.swift` | Calendar sources |
| `Updater.swift` | Signed self-updates from GitHub releases |
| `build.sh`, `package.sh`, `release.sh` | Build, make the DMG, publish a release |

## Seeing your change without running the app

The app can draw its own art and menus into PNGs, which is handy for pixel art and layout:

```bash
B="Pocket Pet.app/Contents/MacOS/PocketPet"
"$B" --sheet out.png bat     # every pose of one pet
"$B" --icons out.png         # snacks, toys and menu icons
"$B" --panel out.png 1       # the menu (0 Pets, 1 Closet, 2 Music, 3 Focus, 4 Settings)
"$B" --screens out.png       # the menu and cards side by side
"$B" --widget-shot out.png   # the Mac widget in every state
```

## Making changes

1. Fork the repo and create a branch off `main`.
2. Keep changes focused: one logical change per pull request.
3. Check that `./build.sh` succeeds, then run the app and try your change on the desktop.
4. Keep it light: the pet should sit near 0–1% CPU while it rests. Avoid timers that run when nothing is happening.

## Commit messages

- Start with a verb, as if giving an instruction: `Add`, `Fix`, `Redraw`, `Remove`.
- Keep the first line under 72 characters, with no full stop. One change per commit.
- If it needs explaining, leave a blank line and say why in the body.

```
Fix popcorn appearing during video calls

Calls hold the screen awake just like a video does, so check that a
player is really running before the popcorn comes out.
```

## Submitting a pull request

- Describe *why* the change is needed, not just what it does.
- Reference the issue it closes, if any (`Closes #123`).
- Screenshots or a short recording help a lot for anything visual.

## Reporting bugs

Use the [bug report template](.github/ISSUE_TEMPLATE/bug_report.md). Include steps to reproduce, what you expected and
what actually happened, plus your macOS version.

## Releasing (maintainer)

`./release.sh <version> "what's new"` builds the app, signs the update and publishes the release. It needs the update key
and code signing certificate in `~/.pocketpet`. The app only accepts updates signed with that key, and the certificate
lets macOS keep the app's permissions between versions.

The Google sign-in client is kept out of the repo at `~/.pocketpet/google-client.json`, and `build.sh` puts it into the
app. Builds without it can still use a calendar link, the Mac's calendars or a Google Cloud client of your own.
