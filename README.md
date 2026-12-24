<p align="center">
  <img src="assets/readme/banner.gif" width="100%" alt="Pocket Pet: a little pixel pet that lives on your Mac">
</p>

<p align="center">
  <a href="https://github.com/d1v4nchik/Pocket-Pet/releases/latest/download/Pocket.Pet.dmg"><b>Download</b></a> ·
  <a href="https://d1v4nchik.github.io/Pocket-Pet/">Website</a> ·
  <a href="docs/guide.md">Guide</a> ·
  <a href="https://github.com/d1v4nchik/Pocket-Pet/releases">Release notes</a>
</p>

Pocket Pet is a free desktop pet for macOS. It walks along the bottom of your screen, reacts to what you're doing and
naps when you're away. It can also remind you to drink water and tell you what's next on your calendar.

<img src="assets/readme/moments.gif" width="100%" alt="Pets typing on a laptop, eating popcorn, wearing headphones, napping, drinking water and floating down on an umbrella">

## Install

Paste this into Terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/d1v4nchik/Pocket-Pet/main/install.sh | bash
```

Or download the [DMG](https://github.com/d1v4nchik/Pocket-Pet/releases/latest/download/Pocket.Pet.dmg) and drag Pocket Pet
onto Applications. With the DMG, macOS asks you to [allow the app](docs/guide.md#opening-the-dmg-version) the first time.

Requires macOS 13 or newer, on Apple Silicon or Intel. Updates install from inside the app.

## Features

- Types when you type, watches videos with popcorn and puts on headphones for your music
- Moves out of the way in fullscreen, and asks whether to hide when you share your screen
- Sits and reads with you while you study
- Reminds you about water, habits, calendar events and homework
- Shows what's playing in Spotify, Apple Music and other players, with controls
- Dresses up in hats, glasses, scarves and bow ties
- Plays with up to four other pets at once

## Pets

<img src="assets/readme/pets.gif" width="100%" alt="Goose, parrot, ginger cat, Siamese cat, tabby cat, calico cat, dalmatian, fox, tortoise, red panda, bat, shark, rat, sheep and giraffe">

## Privacy

There are no accounts, analytics or tracking. Pocket Pet knows that you're typing, never what you type. Read the
[privacy policy](https://d1v4nchik.github.io/Pocket-Pet/privacy.html) for the details.

## Building

You need Apple's command line tools (`xcode-select --install`).

```bash
git clone https://github.com/d1v4nchik/Pocket-Pet.git
cd Pocket-Pet
./build.sh && open "Pocket Pet.app"
```

Bug reports, ideas and pixel art are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[GPL-3.0](LICENSE). Pocket Pet isn't affiliated with Apple, Google or Spotify.
