# Live Wallpaper — setup instructions

A tiny Swift app that loops your `.mov` file directly on the desktop, behind
your icons, on every Space. It bypasses macOS's screensaver/wallpaper system
entirely, so it doesn't have the static-frame or single-loop-then-black
issues you hit with the native approach.

## 1. Move the files onto your Mac

Copy this whole `LiveWallpaper` folder to somewhere permanent, e.g.:

```
~/LiveWallpaper/
```

Also put your exported `.mov` somewhere permanent, e.g.:

```
~/Movies/wallpaper.mov
```

## 2. Compile it

Open Terminal:

```bash
cd ~/LiveWallpaper
swiftc main.swift -o LiveWallpaper -framework Cocoa -framework AVFoundation -O
```

This produces a `LiveWallpaper` binary in that folder. No Xcode project needed.

## 3. Test it first (run in the foreground)

```bash
./LiveWallpaper ~/Movies/wallpaper.mov
```

Your video should immediately start looping on the desktop, behind your
icons, seamlessly (no black flash between loops). Press `Ctrl+C` in Terminal
to stop it and confirm your desktop goes back to normal.

If nothing shows up, double check the path you passed matches exactly where
the `.mov` actually lives (`ls ~/Movies/wallpaper.mov` to confirm).

## 4. Make it start automatically at login

Open `com.example.livewallpaper.plist` and replace `YOUR_USERNAME` in both
paths with your actual macOS username (or the full paths you used in step 1),
then install it:

```bash
cp com.example.livewallpaper.plist ~/Library/LaunchAgents/
launchctl load ~/Library/LaunchAgents/com.example.livewallpaper.plist
```

It'll now launch automatically every time you log in. To start it right now
without logging out:

```bash
launchctl start com.example.livewallpaper
```

## Stopping / uninstalling

Stop it immediately:

```bash
killall LiveWallpaper
```

Remove it from login items permanently:

```bash
launchctl unload ~/Library/LaunchAgents/com.example.livewallpaper.plist
rm ~/Library/LaunchAgents/com.example.livewallpaper.plist
```

## Notes

- **Battery/CPU**: this keeps a video decoding continuously, so expect
  somewhat higher CPU/GPU usage and faster battery drain than a static
  wallpaper — same tradeoff as any live wallpaper app.
- **Audio**: muted by default (`player.isMuted = true` in `main.swift`).
  Remove that line if you want sound.
- **Multiple monitors**: handled automatically — it creates one looping
  window per connected screen, and rebuilds them if you plug/unplug a
  display.
- **Power saving**: playback automatically pauses whenever the desktop isn't
  actually visible (e.g. a maximized or full-screen app is covering it) or
  the Mac is asleep, and resumes the moment the desktop is visible again.
  This is expected behavior, not a bug — if you maximize a window and don't
  see the video, that's it correctly saving CPU/battery.
- **Logs**: if it doesn't launch via LaunchAgent, check
  `/tmp/livewallpaper.log` and `/tmp/livewallpaper.err` for errors.
