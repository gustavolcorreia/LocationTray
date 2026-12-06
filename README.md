# LocationTray

A lightweight, native macOS menu bar application built with **Swift** and **AppKit** to monitor and switch macOS Network Locations effortlessly.

---

## Features

* **Dynamic Location Discovery:** Automatically detects all configured macOS Network Locations (`networksetup -listlocations`) without hardcoded profiles.
* **Real-Time External Sync:** Passively listens to macOS `SCDynamicStore` (`SystemConfiguration`) events with zero CPU polling—automatically updating the menu bar if you switch locations via ` > Location` or System Settings.
* **Visual Status Indicator & Short Aliases:** Displays a customizable SF Symbol icon, color, and active location name (or optional **Short Alias**, auto-truncated at 22 characters) directly in the macOS menu bar.
* **Left-Click Menu:** Opens a clean dropdown listing all discovered locations (with a checkmark on the active one), **Settings / Config...**, **Check for Updates...**, and **Quit**.
* **Right-Click Quick-Toggle:** Instantly toggles between a user-defined pair of **2 favorite locations** without opening a menu (gracefully falling back to the full menu if fewer than 2 locations exist).
* **Native Settings Window:** Customize icons, colors, and short aliases per location, configure the 2-slot quick-toggle pair, and enable **Launch at Login** (`SMAppService`).
* **Native Update Checker:** Compares local SemVer (`CFBundleShortVersionString`) against a remote `version.json` manifest using `URLSession` and presents native `NSAlert` prompts.
* **Zero External Dependencies:** Compiled directly via `swiftc` and packaged into a universal `.dmg` (`hdiutil` + `codesign`) with no third-party libraries.

---

## Architecture (MVC)

The project strictly follows the **Model-View-Controller (MVC)** pattern and Object-Oriented principles:

```text
LocationTray/
├── Info.plist                         # Background agent & SemVer metadata (LSUIElement = true)
├── Makefile                           # Build, ad-hoc signing, LaunchServices refresh & install
├── release.sh                         # Universal binary (arm64 + x86_64) & native .dmg packager
├── version.json                       # Remote update manifest template
├── CHANGELOG.md                       # Keep a Changelog + SemVer 2.0.0 release history
├── main.swift                         # Application entry point
├── Models/
│   ├── NetworkLocation.swift        # Location entity, alias truncation, colors & SF Symbols
│   └── AppSettings.swift            # UserDefaults persistence and SMAppService Launch at Login
├── Services/
│   ├── NetworkLocationManager.swift # System CLI wrapper & SCDynamicStore external observer
│   └── UpdateChecker.swift          # Native URLSession SemVer update checker & NSAlert UI
├── Views/
│   ├── TrayView.swift               # NSStatusItem appearance and left-click NSMenu
│   └── SettingsWindowController.swift # Native NSWindow for visual, alias & toggle configuration
└── Controllers/
    └── TrayController.swift         # Coordinates mouse events, observers, settings & updates
```

---

## Requirements

* **macOS 13.0 (Ventura)** or later (tested on macOS 27.2.1).
* **Xcode Command Line Tools** (`swiftc`, `codesign`, `lipo`, `hdiutil`).

---

## Build, Install & Release

1. **Clone the repository:**
   ```bash
   git clone https://github.com/gustavolcorreia/LocationTray.git
   cd LocationTray
   ```

2. **Compile, sign, and install locally to `/Applications`:**
   ```bash
   make install
   ```
   *(Note: Installing to `/Applications` is required for macOS `SMAppService` Launch at Login to register properly.)*

3. **Package a Universal `.dmg` installer (`LocationTray-vX.Y.Z.dmg`):**
   ```bash
   make release
   ```
   *(For public notarized distribution, pass `SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" ./release.sh`.)*

4. **Available `Makefile` targets:**
   * `make build` — Compiles the Swift sources into `LocationTray.app`.
   * `make sign` — Applies an ad-hoc signature (`codesign`) to the app bundle.
   * `make install` — Builds, signs, copies to `/Applications`, refreshes LaunchServices, and launches the app.
   * `make release` — Runs `./release.sh` to create a universal `.dmg` installer.
   * `make clean` — Removes local build artifacts (`LocationTray.app`, `*.dmg`, `dmg_staging`).

---

## Usage

| Action | Behavior |
| :--- | :--- |
| **Left-Click** on tray icon | Opens the full menu with all discovered locations, **Settings / Config...**, **Check for Updates...**, and **Quit**. |
| **Right-Click** on tray icon | Immediately toggles between the **2 locations** selected in the *2-Slot Toggle* column. |
| **Settings / Config...** | Opens the configuration window to assign custom **Icons**, **Colors**, and **Short Aliases**, pick the **2-Slot Toggle** pair, and toggle **Launch at Login**. |

---

## Troubleshooting

* **App blocked on another Mac (ad-hoc builds):** If you copy an ad-hoc signed `LocationTray.app` to another machine without Apple notarization, clear the Gatekeeper quarantine attribute once:
  ```bash
  xattr -cr /Applications/LocationTray.app
  ```
* **Icon hidden behind MacBook Notch:** Set a concise **Short Alias** in **Settings / Config...** or remove unused menu bar items so `LocationTray` remains visible.
