import Cocoa

/// Coordinates user interactions between `TrayView`, `SettingsWindowController`, and `NetworkLocationManager`.
final class TrayController: NSObject, NSApplicationDelegate, TrayViewDelegate, SettingsWindowDelegate {

    private let settings: AppSettings
    private let locationManager: NetworkLocationManager
    private let trayView: TrayView
    private lazy var settingsWindowController: SettingsWindowController = {
        let controller = SettingsWindowController(settings: settings, locationManager: locationManager)
        controller.settingsDelegate = self
        return controller
    }()

    override init() {
        self.settings = AppSettings()
        self.locationManager = NetworkLocationManager(settings: settings)
        self.trayView = TrayView()
        super.init()
        self.trayView.delegate = self

        self.locationManager.onExternalLocationChange = { [weak self] in
            self?.refreshUI()
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        trayView.configureButton(target: self, action: #selector(handleTrayClick(_:)))
        locationManager.startMonitoringExternalChanges()
        refreshUI()
    }

    func applicationWillTerminate(_ notification: Notification) {
        locationManager.stopMonitoringExternalChanges()
    }

    /// Handles left-click (opens full menu) and right-click (executes favorite pair toggle).
    @objc private func handleTrayClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }

        if event.type == .leftMouseUp {
            openFullMenu()
        } else if event.type == .rightMouseUp {
            if let updatedLocation = locationManager.toggleFavoriteLocations() {
                trayView.updateAppearance(for: updatedLocation)
            } else {
                openFullMenu()
            }
        }
    }

    private func openFullMenu() {
        let locations = locationManager.getAllLocations()
        let current = locationManager.getCurrentLocation()
        trayView.showMainMenu(locations: locations, currentLocation: current)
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

    func didSelectOpenSettings() {
        settingsWindowController.showWindowAndFocus()
    }

    func didSelectQuit() {
        NSApp.terminate(nil)
    }

    // MARK: - SettingsWindowDelegate

    func settingsDidUpdateAppearance() {
        refreshUI()
    }
}
