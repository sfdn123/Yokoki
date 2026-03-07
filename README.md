# Yokoki

Yokoki is a macOS menu bar app for temporarily placing files on the edges of the main display.

It lives in the menu bar as `Yokoki`, opens a floating shelf when a file drag approaches the configured edge, and lets you drop files there for short-term holding. The shelf can stick to any edge of the main display, can be resized, and restores its size and position after relaunch.

## Install

Requirements:

- macOS
- Xcode installed

From the project root, run:

```bash
./scripts/install_app.sh
```

This does the following:

1. Builds the app in `Release`
2. Creates `~/Applications` if needed
3. Copies `Yokoki.app` to `~/Applications/Yokoki.app`

After install, launch it with:

```bash
open ~/Applications/Yokoki.app
```

## Notes

- The app is a menu bar resident app, so it appears in the top-right menu bar as `Yokoki`.
- On first launch, macOS may ask for Accessibility permission. This is needed for global drag detection.
- Open `Settings...` from the menu bar to turn desktop shelf display on or off, and choose `Top`, `Right`, `Bottom`, or `Left` for the shelf position.
- Shelf size, edge, and offset are saved automatically and restored on the next launch.
- The install script overwrites the existing `~/Applications/Yokoki.app` if it already exists.
