import Cocoa
import SystemConfiguration

/// Handles macOS system CLI calls and real-time `SCDynamicStore` monitoring for network locations.
final class NetworkLocationManager {

    private let settings: AppSettings
    private var dynamicStore: SCDynamicStore?
    private var runLoopSource: CFRunLoopSource?

    /// Invoked on the main thread whenever macOS network settings change externally.
    var onExternalLocationChange: (() -> Void)?

    init(settings: AppSettings) {
        self.settings = settings
    }

    deinit {
        stopMonitoringExternalChanges()
    }

    /// Starts passive event-driven monitoring via `SCDynamicStore` (zero CPU polling).
    func startMonitoringExternalChanges() {
        var context = SCDynamicStoreContext(
            version: 0,
            info: Unmanaged.passUnretained(self).toOpaque(),
            retain: nil,
            release: nil,
            copyDescription: nil
        )

        let callback: SCDynamicStoreCallBack = { _, _, info in
            guard let info = info else { return }
            let manager = Unmanaged<NetworkLocationManager>.fromOpaque(info).takeUnretainedValue()
            DispatchQueue.main.async {
                manager.onExternalLocationChange?()
            }
        }

        guard let store = SCDynamicStoreCreate(nil, "com.local.locationtray.monitor" as CFString, callback, &context) else {
            return
        }

        // Watch macOS network configuration set changes
        let keys = ["Setup:/"] as CFArray
        SCDynamicStoreSetNotificationKeys(store, keys, nil)

        if let source = SCDynamicStoreCreateRunLoopSource(nil, store, 0) {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
            self.dynamicStore = store
            self.runLoopSource = source
        }
    }

    /// Stops `SCDynamicStore` monitoring and cleans up the run loop source.
    func stopMonitoringExternalChanges() {
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        runLoopSource = nil
        dynamicStore = nil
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
            return NetworkLocation(name: name, alias: style.alias, colorHex: style.colorHex, symbolName: style.symbolName)
        }
    }

    /// Retrieves the currently active macOS network location.
    func getCurrentLocation() -> NetworkLocation {
        let output = executeCommand("/usr/sbin/networksetup", arguments: ["-getcurrentlocation"])
        let currentName = output.trimmingCharacters(in: .whitespacesAndNewlines)
        let style = settings.style(for: currentName)
        return NetworkLocation(name: currentName, alias: style.alias, colorHex: style.colorHex, symbolName: style.symbolName)
    }

    /// Switches the active macOS network location to the target profile name.
    func switchTo(locationName: String) {
        _ = executeCommand("/usr/sbin/scselect", arguments: [locationName])
        sendNotification(message: locationName, title: "Network Location")
    }

    /// Toggles exclusively between the two configured favorite locations.
    /// - Returns: The newly activated `NetworkLocation`, or `nil` if fewer than 2 locations exist.
    @discardableResult
    func toggleFavoriteLocations() -> NetworkLocation? {
        let allLocations = getAllLocations()
        guard allLocations.count >= 2 else {
            sendNotification(
                message: "Configure at least 2 network locations to use Quick-Toggle.",
                title: "LocationTray"
            )
            return nil
        }

        let pair = settings.quickToggleLocations
        let primary = pair.indices.contains(0) ? pair[0] : allLocations[0].name
        let secondary = pair.indices.contains(1) ? pair[1] : allLocations[1].name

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

    /// Displays a clean macOS banner notification.
    private func sendNotification(message: String, title: String) {
        let escapedMsg = message.replacingOccurrences(of: "\"", with: "\\\"")
        let escapedTitle = title.replacingOccurrences(of: "\"", with: "\\\"")
        let script = "display notification \"\(escapedMsg)\" with title \"\(escapedTitle)\""
        _ = executeCommand("/usr/bin/osascript", arguments: ["-e", script])
    }
}
