import Foundation
import ServiceManagement

/// Manages persistent user preferences and macOS Launch at Login state.
final class AppSettings {

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let quickToggleLocations = "quickToggleLocations"
        static let locationStyles = "locationStyles"
    }

    /// Ordered list of up to two location names used in right-click quick-toggle.
    var quickToggleLocations: [String] {
        get { defaults.stringArray(forKey: Keys.quickToggleLocations) ?? [] }
        set { defaults.set(Array(newValue.prefix(2)), forKey: Keys.quickToggleLocations) }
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

    /// Provides smart default visual styles based on location naming patterns.
    private func defaultStyle(for locationName: String) -> (colorHex: String, symbolName: String) {
        if locationName.localizedCaseInsensitiveContains("DNS") {
            return (LocationColorOption.green.rawValue, LocationIconOption.shield.rawValue)
        } else if locationName.localizedCaseInsensitiveContains("Auto") || locationName.localizedCaseInsensitiveContains("DHCP") {
            return (LocationColorOption.orange.rawValue, LocationIconOption.globe.rawValue)
        }
        return (LocationColorOption.blue.rawValue, LocationIconOption.network.rawValue)
    }
}
