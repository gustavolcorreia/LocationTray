import Cocoa
import UserNotifications

/// Handles macOS system calls to read and switch network locations.
final class NetworkLocationManager {

    /// Retrieves the currently active macOS network location.
    /// - Returns: A matching `NetworkLocation` case, or `nil` if unrecognized.
    func getCurrentLocation() -> NetworkLocation? {
        let output = executeCommand("/usr/sbin/networksetup", arguments: ["-getcurrentlocation"])
        let trimmedName = output.trimmingCharacters(in: .whitespacesAndNewlines)
        return NetworkLocation(rawValue: trimmedName)
    }

    /// Switches the active macOS network location to the target profile.
    /// - Parameter location: The target `NetworkLocation` to activate.
    func switchTo(_ location: NetworkLocation) {
        _ = executeCommand("/usr/sbin/scselect", arguments: [location.rawValue])
        sendNotification(for: location)
    }

    /// Toggles between `adminStatic` and `adminStaticDNS`.
    /// - Returns: The newly activated `NetworkLocation`.
    @discardableResult
    func toggleAdminLocations() -> NetworkLocation {
        let current = getCurrentLocation()
        let nextLocation: NetworkLocation = (current == .adminStatic) ? .adminStaticDNS : .adminStatic
        switchTo(nextLocation)
        return nextLocation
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
    private func sendNotification(for location: NetworkLocation) {
        let script = "display notification \"\(location.rawValue)\" with title \"Localização de Rede\""
        _ = executeCommand("/usr/bin/osascript", arguments: ["-e", script])
    }
}
