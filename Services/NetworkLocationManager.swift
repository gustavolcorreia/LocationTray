import Cocoa

/// Handles macOS system CLI calls to discover, read, and switch network locations.
final class NetworkLocationManager {

    private let settings: AppSettings

    init(settings: AppSettings) {
        self.settings = settings
    }

    /// Discovers all configured network locations on the system.
    func getAllLocations() -> [NetworkLocation] {
        let output = executeCommand("/usr/sbin/networksetup", arguments: ["-listlocations"])
        let names = output
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        return names.map { name in
            let style = settings.style(for: name)
            return NetworkLocation(name: name, colorHex: style.colorHex, symbolName: style.symbolName)
        }
    }

    /// Retrieves the currently active macOS network location.
    func getCurrentLocation() -> NetworkLocation {
        let output = executeCommand("/usr/sbin/networksetup", arguments: ["-getcurrentlocation"])
        let currentName = output.trimmingCharacters(in: .whitespacesAndNewlines)
        let style = settings.style(for: currentName)
        return NetworkLocation(name: currentName, colorHex: style.colorHex, symbolName: style.symbolName)
    }

    /// Switches the active macOS network location to the target profile name.
    func switchTo(locationName: String) {
        _ = executeCommand("/usr/sbin/scselect", arguments: [locationName])
        sendNotification(for: locationName)
    }

    /// Toggles exclusively between the two configured favorite locations.
    /// - Returns: The newly activated `NetworkLocation`, or `nil` if pair is not configured.
    @discardableResult
    func toggleFavoriteLocations() -> NetworkLocation? {
        let allLocations = getAllLocations()
        guard allLocations.count >= 2 else { return nil }

        // Use configured pair, or fallback to the first two discovered locations
        let primary = settings.primaryToggleLocation ?? allLocations[0].name
        let secondary = settings.secondaryToggleLocation ?? allLocations[1].name

        let current = getCurrentLocation().name
        let targetName = (current == primary) ? secondary : primary

        switchTo(locationName: targetName)
        return getCurrentLocation()
    }

    /// Executes a shell binary synchronously and returns standard output.
    private func executeCommand(_ launchPath: String, arguments: [String]) -> String {
        let process = Process()
        let pipe = Pipe()

        process.executableURL = URL(fileURLWithPath: launchPath)
        process.arguments = arguments
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice

        do {
            try process.run()
            process.waitUntilExit()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8) ?? ""
        } catch {
            return ""
        }
    }

    /// Displays a macOS banner notification confirming the network switch.
    private func sendNotification(for locationName: String) {
        let script = "display notification \"\(locationName)\" with title \"Network Location\""
        _ = executeCommand("/usr/bin/osascript", arguments: ["-e", script])
    }
}
