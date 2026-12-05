import Foundation
import ServiceManagement

/// Manages persistent user preferences and macOS Launch at Login state.
final class AppSettings {

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let primaryToggleLocation = "primaryToggleLocation"
        static let secondaryToggleLocation = "secondaryToggleLocation"
        static let locationStyles = "locationStyles"
    }

    /// First location used in the right-click quick-toggle pair.
    var primaryToggleLocation: String? {
        get { defaults.string(forKey: Keys.primaryToggleLocation) }
        set { defaults.set(newValue, forKey: Keys.primaryToggleLocation) }
    }

    /// Second location used in the right-click quick-toggle pair.
    var secondaryToggleLocation: String? {
        get { defaults.string(forKey: Keys.secondaryToggleLocation) }
        set { defaults.set(newValue, forKey: Keys.secondaryToggleLocation) }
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

    /// Retrieves saved color and icon for a given location name, applying smart defaults if unset.
    func style(for locationName: String) -> (colorHex: String, symbolName: String) {
        let allStyles = defaults.dictionary(forKey: Keys.locationStyles) as? [String: [String: String]] ?? [:]
        if let saved = allStyles[locationName],
           let color = saved["color"],
           let icon = saved["icon"] {
            return (color, icon)
        }

        // Smart default fallbacks based on common naming conventions
        if locationName.localizedCaseInsensitiveContains("DNS") {
            return (LocationColorOption.green.rawValue, LocationIconOption.shield.rawValue)
        } else if locationName.localizedCaseInsensitiveContains("Auto") || locationName.localizedCaseInsensitiveContains("DHCP") {
            return (LocationColorOption.orange.rawValue, LocationIconOption.globe.rawValue)
        }
        return (LocationColorOption.blue.rawValue, LocationIconOption.network.rawValue)
    }

    /// Persists custom color hex and SF Symbol name for a specific location.
    func updateStyle(for locationName: String, colorHex: String? = nil, symbolName: String? = nil) {
        var allStyles = defaults.dictionary(forKey: Keys.locationStyles) as? [String: [String: String]] ?? [:]
        let current = style(for: locationName)

        allStyles[locationName] = [
            "color": colorHex ?? current.colorHex,
            "icon": symbolName ?? current.symbolName
        ]
        defaults.set(allStyles, forKey: Keys.locationStyles)
    }
}
