# Pocket Pet guide

## Controls

| To | Do this |
|---|---|
| Open the menu | Click the paw in the menu bar, or right-click the pet |
| Bring back a hidden pet | Press Control-Option-P, or open Pocket Pet again |
| See today's calendar | Double-click the pet |
| Control music | Click the pet while music plays |
| Stroke it | Move the cursor over it |
| High-five it | Rest the cursor on it, then click |
| Throw it | Drag it and let go |
| Make it follow you | Click the map pin in the menu |
| Make it stay in one spot | Click the paw button in the menu |

## Connections

Connections are optional. Find them in Settings › Advanced Settings › Connections.

| | Works with | Needs |
|---|---|---|
| Calendar | Google sign-in, a private calendar link (Google, Outlook, iCloud, ManageBac), or the calendars on your Mac | Nothing, or Calendar access |
| Music | Spotify and Apple Music, or any other player through the media keys. A Spotify account adds the queue and search | Permission to control the app, or Accessibility for other players |
| Notification bell | Unread messages in browser tabs, and notifications from every app | Permission to control the browser, or Accessibility for every app |

## Troubleshooting

### Opening the DMG version

Pocket Pet isn't notarized by Apple, so macOS stops it the first time. Open System Settings › Privacy & Security, scroll
down and click **Open Anyway**.

If that asks for an admin password you don't have, paste this into Terminal and open Pocket Pet again. If you put it in
the main Applications folder, leave out the `~`.

```bash
xattr -dr com.apple.quarantine ~/Applications/Pocket\ Pet.app
```

### The bell or media keys don't work

If Accessibility is already on, the switch may belong to an older copy of the app. In System Settings › Privacy &
Security › Accessibility, remove Pocket Pet with **−**, then add it again with **+**.
