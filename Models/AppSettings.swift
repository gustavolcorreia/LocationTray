import Foundation
import ServiceManagement
import Carbon

/// Represents a configurable global keyboard shortcut.
struct HotkeyConfig: Equatable {
    var isEnabled: Bool
    var keyCode: UInt32
    var modifiers: UInt32

    /// Default shortcut: Control + Option + L (keyCode 37)
    static let defaultShortcut = HotkeyConfig(
        isEnabled: true,
        keyCode: UInt32(kVK_ANSI_L),
        modifiers: UInt32(controlKey | optionKey)
    )

    /// Human-readable representation of the configured shortcut (e.g. "⌃⌥L").
    var displayString: String {
        var result = ""
        if (modifiers & UInt32(controlKey)) != 0 { result += "⌃" }
        if (modifiers & UInt32(optionKey)) != 0 { result += "⌥" }
        if (modifiers & UInt32(shiftKey)) != 0 { result += "⇧" }
        if (modifiers & UInt32(cmdKey)) != 0 { result += "⌘" }
        result += HotkeyConfig.keyCodeToString(keyCode)
        return result
    }

    static func keyCodeToString(_ code: UInt32) -> String {
        let mapping: [UInt32: String] = [
            0: "A", 1: "S", 2: "D", 3: "F", 4: "H", 5: "G", 6: "Z", 7: "X",
            8: "C", 9: "V", 11: "B", 12: "Q", 13: "W", 14: "E", 15: "R",
            16: "Y", 17: "T", 18: "1", 19: "2", 20: "3", 21: "4", 22: "6",
            23: "5", 25: "9", 26: "7", 28: "8", 29: "0", 31: "O", 32: "U",
            34: "I", 35: "P", 37: "L", 38: "J", 40: "K", 45: "N", 46: "M"
        ]
        return mapping[code] ?? "Key(\(code))"
    }
}

/// Manages persistent user preferences and macOS Launch at Login state.
final class AppSettings {

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let quickToggleLocations = "quickToggleLocations"
        static let locationStyles = "locationStyles"
        static let hotkeyEnabled = "hotkeyEnabled"
        static let hotkeyKeyCode = "hotkeyKeyCode"
        static let hotkeyModifiers = "hotkeyModifiers"
    }

    /// Ordered list of up to two location names used in right-click quick-toggle.
    var quickToggleLocations: [String] {
        get { defaults.stringArray(forKey: Keys.quickToggleLocations) ?? [] }
        set { defaults.set(Array(newValue.prefix(2)), forKey: Keys.quickToggleLocations) }
    }

    /// Global hotkey configuration for quick-toggling locations from anywhere in macOS.
    var hotkeyConfig: HotkeyConfig {
        get {
            if defaults.object(forKey: Keys.hotkeyKeyCode) == nil {
                return .defaultShortcut
            }
            let enabled = defaults.bool(forKey: Keys.hotkeyEnabled)
            let code = UInt32(defaults.integer(forKey: Keys.hotkeyKeyCode))
            let mods = UInt32(defaults.integer(forKey: Keys.hotkeyModifiers))
            return HotkeyConfig(isEnabled: enabled, keyCode: code, modifiers: mods)
        }
        set {
            defaults.set(newValue.isEnabled, forKey: Keys.hotkeyEnabled)
            defaults.set(Int(newValue.keyCode), forKey: Keys.hotkeyKeyCode)
            defaults.set(Int(newValue.modifiers), forKey: Keys.hotkeyModifiers)
        }
    }

    /// Checks or updates whether the app launches automatically at login (macOS 13+).
    var isLaunchAtLoginEnabled: Bool {
        get {
            return SMAppService.mainApp.status == .enabled
        }
        set {
            do {
                if newValue {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                NSLog("Failed to update Launch at Login status: \(error.localizedDescription)")
            }
        }
    }

    /// Toggles inclusion of a location in the 2-slot right-click quick-toggle list.
    func toggleQuickSlot(for locationName: String) {
        var current = quickToggleLocations
        if let index = current.firstIndex(of: locationName) {
            current.remove(at: index)
        } else {
            if current.count >= 2 {
                current.removeFirst()
            }
            current.append(locationName)
        }
        quickToggleLocations = current
    }

    /// Retrieves saved alias, color, and icon for a given location name, applying smart defaults if unset.
    func style(for locationName: String) -> (alias: String, colorHex: String, symbolName: String) {
        let allStyles = defaults.dictionary(forKey: Keys.locationStyles) as? [String: [String: String]] ?? [:]
        if let saved = allStyles[locationName] {
            let alias = saved["alias"] ?? ""
            let color = saved["color"] ?? defaultStyle(for: locationName).colorHex
            let icon = saved["icon"] ?? defaultStyle(for: locationName).symbolName
            return (alias, color, icon)
        }

        let fallback = defaultStyle(for: locationName)
        return ("", fallback.colorHex, fallback.symbolName)
    }

    /// Persists custom alias, color hex, and SF Symbol name for a specific location.
    func updateStyle(for locationName: String, alias: String? = nil, colorHex: String? = nil, symbolName: String? = nil) {
        var allStyles = defaults.dictionary(forKey: Keys.locationStyles) as? [String: [String: String]] ?? [:]
        let current = style(for: locationName)

        allStyles[locationName] = [
            "alias": alias ?? current.alias,
            "color": colorHex ?? current.colorHex,
            "icon": symbolName ?? current.symbolName
        ]
        defaults.set(allStyles, forKey: Keys.locationStyles)
    }

    private func defaultStyle(for locationName: String) -> (colorHex: String, symbolName: String) {
        if locationName.localizedCaseInsensitiveContains("DNS") {
            return (LocationColorOption.green.rawValue, LocationIconOption.shield.rawValue)
        } else if locationName.localizedCaseInsensitiveContains("Auto") || locationName.localizedCaseInsensitiveContains("DHCP") {
            return (LocationColorOption.orange.rawValue, LocationIconOption.globe.rawValue)
        }
        return (LocationColorOption.blue.rawValue, LocationIconOption.network.rawValue)
    }
}
