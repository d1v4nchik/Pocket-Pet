<div align="center">

<img src="assets/readme/banner.gif" width="100%" alt="Pocket Pet: a cat, a parrot, a dalmatian, a shark, a tortoise and a fox walking along">

**A little pixel pet that lives on your Mac's desktop.**<br>
It wanders around, naps when you're away, types along with you,<br>
watches videos with popcorn and listens to your music in tiny headphones.

[![Latest release](https://img.shields.io/github/v/release/d1v4nchik/Pocket-Pet?style=flat-square&color=ff6fb0&labelColor=211a29)](https://github.com/d1v4nchik/Pocket-Pet/releases/latest)
![macOS 13 or newer](https://img.shields.io/badge/macOS-13%2B-ff6fb0?style=flat-square&labelColor=211a29)
[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-ff6fb0?style=flat-square&labelColor=211a29)](LICENSE)

**[Download for Mac](https://github.com/d1v4nchik/Pocket-Pet/releases/latest/download/Pocket.Pet.dmg)** · [Website](https://d1v4nchik.github.io/Pocket-Pet/) · [What's new](https://github.com/d1v4nchik/Pocket-Pet/releases)

</div>

## Features

<img src="assets/readme/moments.gif" width="100%" alt="A cat typing on a laptop, the dalmatian with popcorn, a cat listening to music, the fox asleep in its nightcap, the parrot with a glass of water and a cat floating down on an umbrella">

- **Reacts to what you do.** It types when you type, grabs popcorn when a video plays, puts on headphones when music is
  on and naps when you step away.
- **Stays out of the way.** In fullscreen apps it climbs to the top edge, and in fullscreen videos it sits in the black
  bar. When you share your screen it asks whether to hide.
- **Studies with you.** Tell it to stay put, hold completely still, or settle down behind a book and read.
- **Keeps you on track.** Water reminders that keep pace with your day, your own habits, a nudge before calendar events
  and a list of homework that's due soon.
- **Controls your music.** Album art, play, skip and search from a card next to your pet.
- **Plays.** Feed it, throw it a toy, let a butterfly out, stroke it, high-five it, or pick it up and throw it.

## Install

macOS 13 or newer, Apple Silicon or Intel. Pocket Pet updates itself once it's installed.

**With Terminal (recommended).** No warnings and no admin password:

```bash
curl -fsSL https://raw.githubusercontent.com/d1v4nchik/Pocket-Pet/main/install.sh | bash
```

This puts Pocket Pet in `~/Applications`, checks its signature and opens it.

**With the DMG.** Download [Pocket.Pet.dmg](https://github.com/d1v4nchik/Pocket-Pet/releases/latest/download/Pocket.Pet.dmg),
open it and drag Pocket Pet onto Applications.

<details>
<summary>macOS says it can't check the app for malicious software</summary>

<br>

Pocket Pet isn't notarized by Apple, so macOS asks the first time you open the DMG version. Open
**System Settings › Privacy & Security**, scroll down and click **Open Anyway**. If that asks for an admin password you
don't have, paste this into Terminal and open Pocket Pet again:

```bash
xattr -dr com.apple.quarantine ~/Applications/Pocket\ Pet.app
```

</details>

## Pets

<table align="center">
<tr>
<td align="center" valign="top" width="20%"><img src="assets/readme/pets/goose.gif" width="112" alt="Honk the goose"><br><b>Honk</b><br><sub>flying around, honking, flopping on its belly</sub></td>
<td align="center" valign="top" width="20%"><img src="assets/readme/pets/parrot.gif" width="112" alt="Kiwi the parrot"><br><b>Kiwi</b><br><sub>saying hello, berries, showing off its tail</sub></td>
<td align="center" valign="top" width="20%"><img src="assets/readme/pets/ginger.gif" width="112" alt="Mango the ginger cat"><br><b>Mango</b><br><sub>fish and chasing your cursor</sub></td>
<td align="center" valign="top" width="20%"><img src="assets/readme/pets/siamese.gif" width="112" alt="Mochi the siamese cat"><br><b>Mochi</b><br><sub>yarn and long grooming sessions</sub></td>
<td align="center" valign="top" width="20%"><img src="assets/readme/pets/tuxedo.gif" width="112" alt="Pebble the tabby cat"><br><b>Pebble</b><br><sub>touching noses with other cats</sub></td>
</tr>
<tr>
<td align="center" valign="top" width="20%"><img src="assets/readme/pets/calico.gif" width="112" alt="Patches the calico cat"><br><b>Patches</b><br><sub>play-fights and yarn</sub></td>
<td align="center" valign="top" width="20%"><img src="assets/readme/pets/dalmatian.gif" width="112" alt="Domino the dalmatian"><br><b>Domino</b><br><sub>bones, balls, zoomies</sub></td>
<td align="center" valign="top" width="20%"><img src="assets/readme/pets/fox.gif" width="112" alt="Ember the fox"><br><b>Ember</b><br><sub>berries and long naps</sub></td>
<td align="center" valign="top" width="20%"><img src="assets/readme/pets/turtle.gif" width="112" alt="Mossy the tortoise"><br><b>Mossy</b><br><sub>strawberries and slow strolls</sub></td>
<td align="center" valign="top" width="20%"><img src="assets/readme/pets/bat.gif" width="112" alt="Luna the bat"><br><b>Luna</b><br><sub>hanging upside down, swooping, fruit</sub></td>
</tr>
<tr>
<td align="center" valign="top" width="20%"><img src="assets/readme/pets/shark.gif" width="112" alt="Bubbles the shark"><br><b>Bubbles</b><br><sub>swimming anywhere, crawling on land</sub></td>
<td align="center" valign="top" width="20%"><img src="assets/readme/pets/rat.gif" width="112" alt="Pip the rat"><br><b>Pip</b><br><sub>cheese, its propeller tail, teasing the cats</sub></td>
<td align="center" valign="top" width="20%"><img src="assets/readme/pets/sheep.gif" width="112" alt="Puff the sheep"><br><b>Puff</b><br><sub>hopping from cloud to cloud, giving Pip rides</sub></td>
</tr>
</table>

Rename any of them, and dress them up from the Closet with hats, glasses and neckwear.

<img src="assets/readme/closet.gif" width="100%" alt="Pets trying on hats, glasses, scarves and bow ties">

Turn on **Several pets at once** in Settings to bring up to five along. They get on like real animals: cats groom each
other and play-fight, dogs and foxes chase, the goose honks at everyone, and Pip hides on Puff's woolly head when a cat
comes by.

## Controls

![The menu, today's calendar, the music card and a water break](docs/menu.png)

| To | Do this |
|---|---|
| Open the menu | Click the paw in the menu bar, or right-click the pet |
| Bring back a hidden pet | Press <kbd>⌃</kbd><kbd>⌥</kbd><kbd>P</kbd>, or open Pocket Pet again |
| See today's calendar | Double-click the pet |
| Control music | Click the pet while music plays |
| Pet it | Stroke it with the cursor |
| High-five it | Rest the cursor on it, then click |
| Throw it | Drag it and let go |
| Make it follow you | The map pin in the menu |
| Make it stay in one spot | The paw button in the menu |

## Connections

All optional, in **Settings › Advanced Settings › Connections**.

| | Works with | Needs |
|---|---|---|
| Calendar | Google sign-in, any private calendar link (Google, Outlook, iCloud, ManageBac), or the calendars on your Mac | Nothing, or Calendar access |
| Music | Spotify and Apple Music, or any other player through the media keys. A Spotify account adds the queue and search | Permission to control the app; Accessibility for other players |
| Notification bell | Unread messages in browser tabs, and notifications from every app | Permission to control the browser; Accessibility for every app |

If Accessibility is on but the bell or media keys don't work, the switch belongs to an older copy. In **System Settings ›
Privacy & Security › Accessibility**, remove Pocket Pet with **−** and add it again with **+**.

## Privacy

Pocket Pet has no accounts, analytics or tracking. It goes online only for the calendar and Spotify account you connect,
album covers, and update checks on GitHub. It knows *that* you're typing, never *what*. See the
[privacy policy](https://d1v4nchik.github.io/Pocket-Pet/privacy.html) and [SECURITY.md](SECURITY.md).

## Build from source

You need macOS 13 or newer and Apple's command line tools (`xcode-select --install`). There are no other dependencies.

```bash
git clone https://github.com/d1v4nchik/Pocket-Pet.git
cd Pocket-Pet
./build.sh && open "Pocket Pet.app"
```

## Contributing

Bug reports, ideas and pixel art are welcome. Start with [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[GPL-3.0](LICENSE) © 2026 d1v4nchik

Pocket Pet is an independent project and isn't affiliated with Apple, Google, Spotify or any other company whose products
it works with.
