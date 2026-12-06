import Cocoa

/// Represents a dynamically discovered macOS network location and its visual metadata.
struct NetworkLocation: Equatable, Hashable {
    let name: String
    var alias: String
    var colorHex: String
    var symbolName: String

    /// Converts the stored hex color string into an `NSColor`.
    var indicatorColor: NSColor {
        return NSColor(hex: colorHex) ?? .systemBlue
    }

    /// Title rendered in the menu bar: uses custom alias if set, or truncates full name at 22 chars.
    var menuBarTitle: String {
        let trimmedAlias = alias.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedAlias.isEmpty {
            return trimmedAlias
        }
        if name.count > 22 {
            let index = name.index(name.startIndex, offsetBy: 22)
            return "\(name[..<index])..."
        }
        return name
    }
}

/// Supported preset colors for location customization.
enum LocationColorOption: String, CaseIterable {
    case blue = "#0A84FF"
    case green = "#34C759"
    case orange = "#FF9F0A"
    case purple = "#BF5AF2"
    case red = "#FF453A"
    case gray = "#8E8E93"

    var displayName: String {
        switch self {
        case .blue: return "Blue"
        case .green: return "Green"
        case .orange: return "Orange"
        case .purple: return "Purple"
        case .red: return "Red"
        case .gray: return "Gray"
        }
    }
}

/// Supported SF Symbols for location customization.
enum LocationIconOption: String, CaseIterable {
    case network = "network"
    case shield = "lock.shield"
    case globe = "globe"
    case wifi = "wifi"
    case server = "server.rack"
    case bolt = "bolt.fill"

    var displayName: String {
        switch self {
        case .network: return "Network"
        case .shield: return "Shield (DNS/VPN)"
        case .globe: return "Globe (Auto)"
        case .wifi: return "Wi-Fi"
        case .server: return "Server"
        case .bolt: return "Fast / Direct"
        }
    }
}

extension NSColor {
    /// Initializes an `NSColor` from a hex string (e.g., "#0A84FF").
    convenience init?(hex: String) {
        var sanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if sanitized.hasPrefix("#") { sanitized.removeFirst() }
        guard sanitized.count == 6, let rgbValue = UInt64(sanitized, radix: 16) else { return nil }

        let red = CGFloat((rgbValue & 0xFF0000) >> 16) / 255.0
        let green = CGFloat((rgbValue & 0x00FF00) >> 8) / 255.0
        let blue = CGFloat(rgbValue & 0x0000FF) / 255.0
        self.init(red: red, green: green, blue: blue, alpha: 1.0)
    }
}
