<div align="center">

<img src="docs/images/app-icon.png" width="112" alt="MacMox Icon" />

# MacMox

**Native macOS mouse customization utility for buttery-smooth 120Hz scrolling, independent mouse scroll direction, linear pointer control, and full button remapping.**

[![Release](https://img.shields.io/github/v/release/sanyaji/macmox?style=flat-square&color=2b5be0)](https://github.com/sanyaji/macmox/releases/latest)
[![Platform](https://img.shields.io/badge/macOS-13%2B%20Universal-1c7ed6?style=flat-square&logo=apple&logoColor=white)](https://github.com/sanyaji/macmox/releases/latest)
[![Swift](https://img.shields.io/badge/Swift-5.10%20%2F%20SwiftUI-F05138?style=flat-square&logo=swift&logoColor=white)](#build-from-source)
[![License](https://img.shields.io/github/license/sanyaji/macmox?style=flat-square&color=2f9e44)](LICENSE)

[**Download Latest Release (.dmg)**](https://github.com/sanyaji/macmox/releases/latest) · [Features](#features) · [Screenshots](#screenshots) · [How to Install](#download--install)

<br />

<img src="docs/images/scrolling.png" alt="MacMox Scrolling Settings" width="820" />

</div>

---

## Features

- **120Hz Smooth Scrolling**: Interpolates discrete mouse wheel ticks into fluid pixel scrolling with customizable step distance, glide duration, rapid-scroll acceleration, and easing curves (`Cubic`, `Quart`, `Expo`, `Linear`).
- **Independent Mouse Scroll Direction**: Reverse vertical or horizontal mouse wheel direction while leaving your MacBook Trackpad and Magic Mouse completely native.
- **Scroll Modifiers**: Hold `Shift` for horizontal scrolling, `Option` for fast dash scrolling, or `Control` to bypass smooth/reverse rules temporarily (e.g., for zooming).
- **Pointer Speed & Linear 1:1 Mode**: Disable macOS pointer acceleration, tune system tracking speed, or enable a subpixel-accurate software sensitivity multiplier — with automatic restore on quit.
- **Full Button Remapping & Drag-to-Scroll**: Remap Middle Click, Side Buttons (Back/Forward), and Buttons 6–7 to navigation, Mission Control, App Exposé, Spaces, editing shortcuts, browser tabs, media/volume controls, **Drag-to-Scroll**, or any custom keyboard shortcut.
- **Per-Application Exceptions**: Disable MacMox completely or selectively toggle off smooth scroll, reverse scroll, or button remapping per app (such as games or 3D/CAD tools).
- **Menu Bar Quick Controls & Live Monitor**: Toggle settings or exclude the active frontmost app directly from the menu bar, inspect connected HID mice, and monitor real-time mouse events.

---

## Screenshots

### Pointer Speed & Linear Mode
Disable macOS pointer acceleration for 1:1 cursor response, adjust tracking speed, or apply a fine software sensitivity multiplier.

<p align="center">
  <img src="docs/images/pointer.png" alt="MacMox Pointer Settings" width="820" />
</p>

### Button Remapping & Interactive Diagram
Click hotspots or press any mouse button to auto-detect and assign system actions, media keys, Drag-to-Scroll, or custom shortcuts.

<p align="center">
  <img src="docs/images/buttons.png" alt="MacMox Button Remapping" width="820" />
</p>

### Per-Application Exceptions
Fine-tune which behaviors are disabled for specific apps like games, CAD, or creative tools.

<p align="center">
  <img src="docs/images/applications.png" alt="MacMox Per-Application Exceptions" width="820" />
</p>

### Live Mouse Event Monitor
Inspect intercepted mouse scroll ticks, continuous trackpad passthrough, and button events in real time.

<p align="center">
  <img src="docs/images/monitor.png" alt="MacMox Live Event Monitor" width="820" />
</p>

---

## Download & Install

1. Download **`MacMox-*-macOS-Universal.dmg`** (supports both **Apple Silicon** and **Intel** Macs running macOS 13+) from [GitHub Releases](https://github.com/sanyaji/macmox/releases/latest).
2. Open the `.dmg` file and drag **MacMox.app** into **Applications**.
3. **First launch:** Because this open-source build is ad-hoc signed without a paid Apple Developer ID certificate, if macOS Gatekeeper blocks opening it, run once in Terminal:
   ```bash
   xattr -cr /Applications/MacMox.app
   ```
   *(Or go to **System Settings → Privacy & Security** and click **Open Anyway**.)*
4. Launch **MacMox** and grant **Accessibility** permission when prompted.

## Accessibility Permission

MacMox uses `CGEventTap` to customize mouse scrolling and button actions globally:

1. Click **Grant Access** (or **Reset & Re-grant**) in the top banner, or open **System Settings → Privacy & Security → Accessibility**.
2. Enable **MacMox**.
3. MacMox detects permission automatically and starts working immediately.

> [!NOTE]
> If you replace an ad-hoc build with a newer build, remove the old **MacMox** entry (`-`) in Accessibility settings or click **Reset & Re-grant** so macOS registers the updated binary signature.

## Build from Source

```bash
# Run unit tests
swift test

# Build native MacMox.app bundle (or pass --universal for arm64 + x86_64)
./scripts/build-app.sh

# Launch the app
open build/MacMox.app
```

To create a release `.dmg` and `.zip`:

```bash
./scripts/package-release.sh 1.0.0
```

## License

Copyright (c) 2026 sanyaji

This project is licensed under the **GNU General Public License v3.0** — see the [LICENSE](LICENSE) file for details.
