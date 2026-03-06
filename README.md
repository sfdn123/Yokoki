# Yokoki

Yokoki is a macOS menu bar app for temporarily placing files on the edges of the main display.

It lives in the menu bar as `Yokoki`, opens a floating shelf when you start dragging files, and lets you drop files there for short-term holding. The shelf can stick to any edge of the main display and can be resized.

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
- The install script overwrites the existing `~/Applications/Yokoki.app` if it already exists.
