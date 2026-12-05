import Cocoa

/// Coordinates user interactions between `TrayView`, `AppSettings`, and `NetworkLocationManager`.
final class TrayController: NSObject, NSApplicationDelegate, TrayViewDelegate {

    private let settings: AppSettings
    private let locationManager: NetworkLocationManager
    private let trayView: TrayView

    override init() {
        self.settings = AppSettings()
        self.locationManager = NetworkLocationManager(settings: settings)
        self.trayView = TrayView()
        super.init()
        self.trayView.delegate = self
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        trayView.configureButton(target: self, action: #selector(handleTrayClick(_:)))
        refreshUI()
    }

    /// Handles left-click (opens full menu) and right-click (executes favorite pair toggle).
    @objc private func handleTrayClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }

        if event.type == .leftMouseUp {
            let locations = locationManager.getAllLocations()
            let current = locationManager.getCurrentLocation()
            trayView.showMainMenu(locations: locations, currentLocation: current, settings: settings)
        } else if event.type == .rightMouseUp {
            if let updatedLocation = locationManager.toggleFavoriteLocations() {
                trayView.updateAppearance(for: updatedLocation)
            }
        }
    }

    /// Synchronizes the tray icon and title with the current macOS system state.
    private func refreshUI() {
        let current = locationManager.getCurrentLocation()
        trayView.updateAppearance(for: current)
    }

    // MARK: - TrayViewDelegate

    func didSelectLocation(_ locationName: String) {
        locationManager.switchTo(locationName: locationName)
        refreshUI()
    }

    func didToggleLaunchAtLogin() {
        settings.isLaunchAtLoginEnabled.toggle()
    }

    func didSelectPrimaryToggle(_ locationName: String) {
        settings.primaryToggleLocation = locationName
    }

    func didSelectSecondaryToggle(_ locationName: String) {
        settings.secondaryToggleLocation = locationName
    }

    func didChangeLocationColor(_ locationName: String, colorHex: String) {
        settings.updateStyle(for: locationName, colorHex: colorHex)
        refreshUI()
    }

    func didChangeLocationIcon(_ locationName: String, symbolName: String) {
        settings.updateStyle(for: locationName, symbolName: symbolName)
        refreshUI()
    }

    func didSelectQuit() {
        NSApp.terminate(nil)
    }
}
