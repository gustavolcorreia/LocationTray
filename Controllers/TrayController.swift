import Cocoa

/// Coordinates user interactions between `TrayView`, `SettingsWindowController`, `AboutWindowController`, `UpdateChecker`, `GlobalHotkeyManager`, and `NetworkLocationManager`.
final class TrayController: NSObject, NSApplicationDelegate, TrayViewDelegate, SettingsWindowDelegate {
    
    private let settings: AppSettings
    private let locationManager: NetworkLocationManager
    private let updateChecker: UpdateChecker
    private let hotkeyManager: GlobalHotkeyManager
    private let trayView: TrayView
    
    private lazy var settingsWindowController: SettingsWindowController = {
        let controller = SettingsWindowController(settings: settings, locationManager: locationManager)
        controller.settingsDelegate = self
        return controller
    }()
    
    private lazy var aboutWindowController: AboutWindowController = {
        return AboutWindowController()
    }()
    
    override init() {
        self.settings = AppSettings()
        self.locationManager = NetworkLocationManager(settings: settings)
        self.updateChecker = UpdateChecker()
        self.hotkeyManager = GlobalHotkeyManager()
        self.trayView = TrayView()
        super.init()
        self.trayView.delegate = self
        
        self.locationManager.onExternalLocationChange = { [weak self] in
            self?.refreshUI()
        }
        
        self.hotkeyManager.onHotkeyTriggered = { [weak self] in
            self?.performQuickToggle()
        }
    }
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        trayView.configureButton(target: self, action: #selector(handleTrayClick(_:)))
        locationManager.startMonitoringExternalChanges()
        hotkeyManager.register(config: settings.hotkeyConfig)
        refreshUI()
        
        // Silent background check on startup
        updateChecker.checkForUpdates(userInitiated: false)
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        locationManager.stopMonitoringExternalChanges()
        hotkeyManager.unregister()
    }
    
    /// Handles left-click (opens full menu) and right-click (executes favorite pair toggle).
    @objc private func handleTrayClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }
        
        if event.type == .leftMouseUp {
            openFullMenu()
        } else if event.type == .rightMouseUp {
            performQuickToggle()
        }
    }
    
    private func performQuickToggle() {
        if let updatedLocation = locationManager.toggleFavoriteLocations() {
            trayView.updateAppearance(for: updatedLocation)
        } else {
            openFullMenu()
        }
    }
    
    private func openFullMenu() {
        let locations = locationManager.getAllLocations()
        let current = locationManager.getCurrentLocation()
        trayView.showMainMenu(
            locations: locations,
            currentLocation: current,
            hotkeyConfig: settings.hotkeyConfig
        )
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
    
    func didSelectQuickToggle() {
        performQuickToggle()
    }
    
    func didSelectOpenSettings() {
        settingsWindowController.showWindowAndFocus()
    }
    
    func didSelectCheckForUpdates() {
        updateChecker.checkForUpdates(userInitiated: true)
    }
    
    func didSelectOpenAbout() {
        aboutWindowController.showWindowAndFocus()
    }
    
    func didSelectQuit() {
        NSApp.terminate(nil)
    }
    
    // MARK: - SettingsWindowDelegate
    
    func settingsDidUpdateAppearance() {
        refreshUI()
    }
    
    func settingsDidUpdateHotkey() {
        hotkeyManager.register(config: settings.hotkeyConfig)
    }
}
