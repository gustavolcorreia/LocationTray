# Changelog

All notable changes to this project will be documented in this file.
The format is based on [Keep a Changelog](https://keepachangelog.com),
and this project adheres to [Semantic Versioning](https://semver.org).

## - 2026-12-06
### Fixed
- Fixed string interpolation when rendering location short aliases in the `Settings / Config` table.

## - 2026-12-06
### Fixed
- Restored valid Apple DTD declaration in `Info.plist` and forced LaunchServices cache refresh (`lsregister -f`) during installation.

## - 2026-12-06
### Fixed
- Retained a strong global reference to `TrayController` in `main.swift` to prevent premature ARC deallocation.

## - 2026-12-06
### Fixed
- Enforced `NSStatusItem` visibility and explicit `.imageLeading` layout on macOS 27.

## - 2026-12-06
### Fixed
- Synchronized release tag and build metadata.

## - 2026-12-06
### Added
- Native update checker (`UpdateChecker`) using `URLSession`, `version.json`, and `NSAlert`.
- Manual **Check for Updates...** menu action and silent background startup check.
- Automated universal `.dmg` packaging and signing script (`release.sh`).

## - 2026-12-06
### Added
- Real-time external network change synchronization via `SCDynamicStore` (zero CPU polling).
- Optional short alias per location with automatic 22-character menu bar truncation.
- Graceful fallback when fewer than 2 network locations exist on the system.

## - 2026-12-05
### Added
- Initial MVC native macOS menu bar application (`LocationTray`).
- Dynamic network location discovery (`networksetup -listlocations`).
- Left-click full menu and right-click 2-slot favorite quick-toggle.
- Native `Settings / Config` window with custom icons, colors, and Launch at Login (`SMAppService`).
