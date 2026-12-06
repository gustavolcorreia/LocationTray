# LocationTray

A lightweight, native macOS menu bar application built with **Swift** and **AppKit** to monitor and switch macOS Network Locations effortlessly.

---

## Features

* **Dynamic Location Discovery:** Automatically detects all configured macOS Network Locations (`networksetup -listlocations`) without hardcoded profiles.
* **Visual Status Indicator:** Displays a customizable SF Symbol icon, color, and active location name directly in the macOS menu bar.
* **Left-Click Menu:** Opens a clean dropdown listing all discovered locations (with a checkmark on the active one), access to **Settings / Config**, and **Quit**.
* **Right-Click Quick-Toggle:** Instantly toggles between a user-defined pair of **2 favorite locations** without opening a menu.
* **Native Settings Window:** Customize icons and colors per location, configure the 2-slot quick-toggle pair, and enable **Launch at Login** (`SMAppService`).
* **Clean Banner Notifications:** Confirms network switches with native macOS notifications displaying only the target location name.
* **Zero External Dependencies:** Compiled directly via `swiftc` with no third-party libraries or Xcode project bloat.

---

## Architecture (MVC)

The project strictly follows the **Model-View-Controller (MVC)** pattern and Object-Oriented principles:

```text
LocationTray/
├── Info.plist                       # Background agent configuration (LSUIElement = true)
├── Makefile                         # Build, ad-hoc code signing, and installation automation
├── main.swift                       # Application entry point
├── Models/
│   ├── NetworkLocation.swift        # Location entity, color presets, and SF Symbol options
│   └── AppSettings.swift            # UserDefaults persistence and SMAppService Launch at Login
├── Services/
│   └── NetworkLocationManager.swift # System CLI wrapper (networksetup, scselect, osascript)
├── Views/
│   ├── TrayView.swift               # NSStatusItem appearance and left-click NSMenu
│   └── SettingsWindowController.swift # Native NSWindow for visual and toggle configuration
└── Controllers/
    └── TrayController.swift         # Coordinates mouse events, settings, and state updates
```

---

## Requirements

* **macOS 13.0 (Ventura)** or later (tested on macOS 27).
* **Xcode Command Line Tools** (`swiftc` and `codesign`).

---

## Build & Installation

1. **Clone the repository:**
   ```bash
   git clone <your-repository-url>
   cd LocationTray
   ```

2. **Compile, sign, and install to `/Applications`:**
   ```bash
   make install
   ```
   *(Note: Installing to `/Applications` is required for macOS `SMAppService` Launch at Login to register properly.)*

3. **Available `Makefile` targets:**
   * `make build` — Compiles the Swift sources into `LocationTray.app`.
   * `make sign` — Applies an ad-hoc signature (`codesign`) to the app bundle.
   * `make install` — Builds, signs, copies to `/Applications`, and launches the app.
   * `make clean` — Removes local build artifacts (`LocationTray.app`).

---

## Usage

| Action | Behavior |
| :--- | :--- |
| **Left-Click** on tray icon | Opens the full menu with all discovered locations, **Settings / Config...**, and **Quit**. |
| **Right-Click** on tray icon | Immediately toggles between the **2 locations** selected in the *2-Slot Toggle* column. |
| **Settings / Config...** | Opens the configuration window to assign custom **Icons** and **Colors**, pick the **2-Slot Toggle** pair, and toggle **Launch at Login**. |

---

## Troubleshooting

* **App blocked on another Mac:** If you copy the compiled `LocationTray.app` to another machine without rebuilding, clear the Gatekeeper quarantine attribute once:
  ```bash
  xattr -cr /Applications/LocationTray.app
  ```
* **Icon hidden behind MacBook Notch:** Remove unused menu bar items or adjust menu bar spacing so `LocationTray` remains visible.
