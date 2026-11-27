# MacMox

A native Swift/SwiftUI macOS mouse customization utility combining the smooth scrolling of **Mos** and the pointer & button customization of **SteerMouse**.

## Features

- **Smooth Scrolling (Mos-style)**: Interpolates discrete mouse wheel ticks into fluid 120Hz pixel scrolling with configurable step distance, glide duration, rapid-scroll acceleration, and easing curves (`Cubic`, `Quart`, `Expo`, `Linear`).
- **Independent Mouse Scroll Direction**: Reverse vertical or horizontal mouse wheel scrolling while leaving your MacBook Trackpad and Magic Mouse untouched.
- **Scroll Modifiers**: Hold `Shift` for horizontal scroll, `Option` for fast dash scrolling, or `Control` to bypass MacMox for zoom/precision.
- **Pointer Speed & Linear Mode (SteerMouse-style)**: Disable macOS pointer acceleration (`Linear 1:1 Mode`), adjust tracking speed, or apply a subpixel-accurate software sensitivity multiplier, with automatic restore on quit.
- **Full Button Remapping**: Remap Middle Click, Side Buttons (Back/Forward), and Buttons 6–7 to navigation, Mission Control, App Exposé, Spaces, editing shortcuts, browser tabs, media/volume controls, **Drag-to-Scroll**, or any custom keyboard shortcut.
- **Per-Application Exceptions**: Disable MacMox completely or selectively disable smooth scroll, reverse scroll, or button remapping per app (e.g., games, CAD, Blender).
- **Live Event Monitor & HID Detection**: Inspect connected external mice and real-time scroll/button events.

## Download & Install

1. Download the latest **`MacMox-*-macOS-Universal.dmg`** (works on both Apple Silicon and Intel Macs running macOS 13+) from [GitHub Releases](https://github.com/sanyaji/macmox/releases/latest).
2. Open the `.dmg` and drag **MacMox.app** into **Applications**.
3. **First launch:** Because this open-source build is ad-hoc signed, if macOS Gatekeeper blocks opening it, run once in Terminal:
   ```bash
   xattr -cr /Applications/MacMox.app
   ```
   *(Or click **Open Anyway** in **System Settings → Privacy & Security**.)*
4. Launch **MacMox** and grant **Accessibility** permission when prompted.

## Build & Run

```bash
# Run unit tests
swift test

# Build MacMox.app bundle
./scripts/build-app.sh

# Launch the app
open build/MacMox.app
```

To install permanently:

```bash
cp -R build/MacMox.app /Applications/
```

## Accessibility Permission

MacMox uses `CGEventTap` to intercept and customize mouse scroll and button events globally. On first launch:

1. Click **Grant Access** in the top banner (or go to **System Settings → Privacy & Security → Accessibility**).
2. Enable **MacMox**.
3. MacMox detects the permission automatically and starts customizing immediately.

## License

Copyright (c) 2026 sanyaji

This project is licensed under the **GNU General Public License v3.0** — see the [LICENSE](LICENSE) file for details.
