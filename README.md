# Twinkle 1.2

A Swift and AppKit menu bar app for macOS 13 Ventura or later. The prebuilt app supports Apple silicon and Intel. It runs locally, with no network calls or third-party runtime libraries.

**[Download Twinkle 1.2 for Mac](https://github.com/Hasindu23/Christmas-/raw/refs/tags/v1.2/Downloads/Twinkle-1.2.zip)** · 2.7 MB · Apple silicon and Intel

[Release notes and checksum](https://github.com/Hasindu23/Christmas-/releases/tag/v1.2)

## On your Mac

If you already have Twinkle running, quit that copy first. If the sparkles are hidden, open Activity Monitor, search for Twinkle, select it and click the stop button, then Quit.

1. Unzip the download. Drag **Twinkle.app** into **Applications** and double-click it.
2. The app is ad hoc signed without Apple notarization. If macOS blocks it as an unidentified developer, review the app first. If you trust it, go to **System Settings → Privacy & Security**, scroll to **Security**, and choose **Open Anyway** for Twinkle. You can also build from the included source.
3. **Twinkle Settings** opens on manual launch. Try **Send Santa** or **Shovel Now**. Both hide the panel so you can watch the animation. Closing the panel leaves the decorations running and click-through.
4. To get the controls back, click the **sparkles** in the menu bar or open **Twinkle.app** again from Applications, Spotlight or a pinned Dock shortcut. This works even if the icon is hidden. Press Command-W to close settings or Command-Q to quit with the panel active.

The menu remembers bulb style, theme, effect, brightness, snowfall, pile depth and Dock width. Open at login is managed by macOS under Login Items. Move the app into Applications before enabling it.

## What to watch for

* The lights hang below the menu bar. Their brightness changes continuously with no on/off blinking. Choose Steady for constant illumination.
* **Pile depth** sets the height of snow on the Dock. Medium starts with a visible 6-point layer and grows to about 19 points before shoveling. Choose Deep for larger drifts or Low for a lighter dusting. The snow tapers around the tree so you can still see the gifts.
* Snowfall controls flake density and how fast snow piles up. At full snowfall the shoveler comes out after about 80 seconds. Set snowfall to zero to clear it immediately. With snowfall on, **Shovel Now** starts a clearing pass with a visible pile even if the snow has only just begun to fall.
* Santa visits every five minutes while the app is running. Send Santa starts an extra flight. Clicking during a flight queues one more. The last three presents fade away before he drops the next three.
* Each screen has its own scene. The best placement is with a visible bottom Dock. Twinkle checks Dock window bounds without requesting screen capture or Accessibility access. When macOS hides those bounds, Twinkle estimates the width. Adjust **Dock width** to align the tree and the snow with your Dock. Move it all the way left to restore automatic detection. With a hidden or side Dock the scene uses the bottom edge instead.

## Build on macOS

Install Apple's Command Line Tools with `xcode-select --install` if needed. Quit any running copy of Twinkle. In Terminal, change to the folder containing this file and run

```sh
bash build.sh --open
```

This compiles for the current Mac, creates and ad hoc signs `build/Twinkle.app`, checks the signature, and opens it. Omit `--open` to build only. No Xcode project is required. The resources are included. Artwork/export.js is only needed to regenerate the artwork.

## Tests

Run the portable Swift checks for scheduling, light curves, preferences, snowfall and clearing with

```sh
mkdir -p build
swiftc Sources/Season.swift Tests/main.swift -o build/SeasonTests
build/SeasonTests
```

After launching on a Mac, check that clicks reach windows and Dock icons under the overlay. Change the theme, try Send Santa, then quit and reopen to check persistence. Adjusting the Dock size or connecting another screen should reposition the decorations.
