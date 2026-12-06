import Cocoa

/// Delegate protocol to forward menu actions back to `TrayController`.
protocol TrayViewDelegate: AnyObject {
    func didSelectLocation(_ locationName: String)
    func didSelectQuickToggle()
    func didSelectOpenSettings()
    func didSelectCheckForUpdates()
    func didSelectOpenAbout()
    func didSelectQuit()
}

/// Manages the visual representation and main menu in the macOS menu bar.
final class TrayView {
    
    let statusItem: NSStatusItem
    weak var delegate: TrayViewDelegate?
    
    init() {
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.statusItem.isVisible = true
        if let button = self.statusItem.button {
            button.imagePosition = .imageLeading
            button.title = " Net"
        }
    }
    
    /// Configures mouse event listeners on the status bar button.
    func configureButton(target: AnyObject, action: Selector) {
        guard let button = statusItem.button else { return }
        button.target = target
        button.action = action
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }
    
    /// Updates the status bar icon, color, and short/truncated title based on the active location.
    func updateAppearance(for location: NetworkLocation) {
        guard let button = statusItem.button else { return }
        
        let symbolName = location.symbolName.isEmpty ? "network" : location.symbolName
        if let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: location.name) {
            let config = NSImage.SymbolConfiguration(pointSize: 13, weight: .semibold)
                .applying(NSImage.SymbolConfiguration(paletteColors: [location.indicatorColor]))
            button.image = image.withSymbolConfiguration(config)
        }
        
        let displayTitle = location.menuBarTitle.isEmpty ? "Location" : location.menuBarTitle
        let attributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: location.indicatorColor,
            .font: NSFont.systemFont(ofSize: 12, weight: .semibold)
        ]
        button.title = " \(displayTitle)"
        button.attributedTitle = NSAttributedString(string: " \(displayTitle)", attributes: attributes)
        statusItem.isVisible = true
    }
    
    /// Builds and displays the main menu on left-click with full location names.
    func showMainMenu(locations: [NetworkLocation], currentLocation: NetworkLocation, hotkeyConfig: HotkeyConfig) {
        let menu = NSMenu()
        
        let headerItem = NSMenuItem(title: "Network Locations", action: nil, keyEquivalent: "")
        headerItem.isEnabled = false
        menu.addItem(headerItem)
        
        for location in locations {
            let item = NSMenuItem(title: location.name, action: #selector(handleLocationSelect(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = location.name
            item.state = (location.name == currentLocation.name) ? .on : .off
            
            if let image = NSImage(systemSymbolName: location.symbolName, accessibilityDescription: nil) {
                let config = NSImage.SymbolConfiguration(paletteColors: [location.indicatorColor])
                item.image = image.withSymbolConfiguration(config)
            }
            menu.addItem(item)
        }
        
        menu.addItem(NSMenuItem.separator())
        
        // Quick-Toggle action showing configured global hotkey hint
        let toggleTitle = hotkeyConfig.isEnabled
        ? "Quick-Toggle Favorites (\(hotkeyConfig.displayString))"
        : "Quick-Toggle Favorites"
        let toggleItem = NSMenuItem(title: toggleTitle, action: #selector(handleQuickToggle), keyEquivalent: "")
        toggleItem.target = self
        toggleItem.image = NSImage(systemSymbolName: "arrow.left.arrow.right", accessibilityDescription: "Quick Toggle")
        menu.addItem(toggleItem)
        
        menu.addItem(NSMenuItem.separator())
        
        let settingsItem = NSMenuItem(title: "Settings / Config...", action: #selector(handleOpenSettings), keyEquivalent: ",")
        settingsItem.target = self
        settingsItem.image = NSImage(systemSymbolName: "gearshape", accessibilityDescription: "Settings")
        menu.addItem(settingsItem)
        
        let updateItem = NSMenuItem(title: "Check for Updates...", action: #selector(handleCheckForUpdates), keyEquivalent: "u")
        updateItem.target = self
        updateItem.image = NSImage(systemSymbolName: "arrow.triangle.2.circlepath", accessibilityDescription: "Check for Updates")
        menu.addItem(updateItem)
        
        let aboutItem = NSMenuItem(title: "About LocationTray", action: #selector(handleOpenAbout), keyEquivalent: "")
        aboutItem.target = self
        aboutItem.image = NSImage(systemSymbolName: "info.circle", accessibilityDescription: "About")
        menu.addItem(aboutItem)
        
        menu.addItem(NSMenuItem.separator())
        
        let quitItem = NSMenuItem(title: "Quit LocationTray", action: #selector(handleQuit), keyEquivalent: "q")
        quitItem.target = self
        quitItem.image = NSImage(systemSymbolName: "power", accessibilityDescription: "Quit")
        menu.addItem(quitItem)
        
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }
    
    @objc private func handleLocationSelect(_ sender: NSMenuItem) {
        guard let name = sender.representedObject as? String else { return }
        delegate?.didSelectLocation(name)
    }
    
    @objc private func handleQuickToggle() {
        delegate?.didSelectQuickToggle()
    }
    
    @objc private func handleOpenSettings() {
        delegate?.didSelectOpenSettings()
    }
    
    @objc private func handleCheckForUpdates() {
        delegate?.didSelectCheckForUpdates()
    }
    
    @objc private func handleOpenAbout() {
        delegate?.didSelectOpenAbout()
    }
    
    @objc private func handleQuit() {
        delegate?.didSelectQuit()
    }
}
