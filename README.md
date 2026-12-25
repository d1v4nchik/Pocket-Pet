<p align="center">
  <img src="assets/readme/banner.gif" width="100%" alt="Pocket Pet, a little pet that lives on your Mac. Pixel pets sit and walk on a Mac desktop">
</p>

<p align="center">
  <a href="https://github.com/d1v4nchik/Pocket-Pet/releases/latest/download/Pocket.Pet.dmg"><b>Download</b></a> ·
  <a href="https://d1v4nchik.github.io/Pocket-Pet/">Website</a> ·
  <a href="docs/guide.md">Guide</a> ·
  <a href="https://github.com/d1v4nchik/Pocket-Pet/releases">Release notes</a>
</p>

Pocket Pet is a free, open source desktop pet for macOS, with 15 pets to choose from.

## What it does

<img src="assets/readme/moments.gif" width="100%" alt="Six pets: typing on a laptop, watching a video with popcorn, listening to music, napping, drinking water and floating down on an umbrella">

- Reminds you about water, habits, calendar events and homework
- Sits and reads with you while you study
- Shows what's playing in Spotify, Apple Music and other players, with controls
- Moves out of the way in fullscreen, and asks whether to hide when you share your screen

## Choose your pet

<img src="assets/readme/pets.gif" width="100%" alt="Goose, parrot, ginger cat, Siamese cat, tabby cat, calico cat, dalmatian, fox, tortoise, red panda, bat, shark, rat, sheep and giraffe">

Up to five can be out at once, and they play together. Every pet can wear hats, glasses, scarves and bow ties.

## Everything in one menu

<img src="assets/readme/menu.png" width="100%" alt="The menu with food, toys and pets, next to today's calendar, the music card and a water break">

Click the paw in your menu bar. The [guide](docs/guide.md) covers the controls and connections.

## Install

Paste this into Terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/d1v4nchik/Pocket-Pet/main/install.sh | bash
```

Or download the [DMG](https://github.com/d1v4nchik/Pocket-Pet/releases/latest/download/Pocket.Pet.dmg) and drag Pocket Pet
onto Applications. With the DMG, macOS asks you to [allow the app](docs/guide.md#opening-the-dmg-version) the first time.

Requires macOS 13 or newer, on Apple Silicon or Intel. Updates install from inside the app.

## Private by design

Nothing is collected. Pocket Pet knows that you're typing, never what you type. If you connect a calendar, it only reads
it, and everything stays on your Mac. Read the [privacy policy](https://d1v4nchik.github.io/Pocket-Pet/privacy.html).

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
