import Cocoa

/// Represents a macOS network location profile and its visual representation.
enum NetworkLocation: String, CaseIterable {
    case adminStatic = "Admin - IP Fixo"
    case adminStaticDNS = "Admin - IP Fixo + DNS"
    case automatic = "Auto - DHCP"

    /// Short title displayed next to the tray icon.
    var shortTitle: String {
        switch self {
        case .adminStatic:
            return "IP Fixo"
        case .adminStaticDNS:
            return "IP + DNS"
        case .automatic:
            return "DHCP"
        }
    }

    /// Indicator color associated with the network profile.
    var indicatorColor: NSColor {
        switch self {
        case .adminStatic:
            return .systemBlue
        case .adminStaticDNS:
            return .systemGreen
        case .automatic:
            return .systemOrange
        }
    }

    /// SF Symbol name representing the connection state.
    var symbolName: String {
        switch self {
        case .adminStatic:
            return "network"
        case .adminStaticDNS:
            return "lock.shield"
        case .automatic:
            return "globe"
        }
    }
}
