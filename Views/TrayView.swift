import Cocoa

/// Delegate protocol to forward menu actions back to `TrayController`.
protocol TrayViewDelegate: AnyObject {
    func didSelectLocation(_ locationName: String)
    func didToggleLaunchAtLogin()
    func didSelectPrimaryToggle(_ locationName: String)
    func didSelectSecondaryToggle(_ locationName: String)
    func didChangeLocationColor(_ locationName: String, colorHex: String)
    func didChangeLocationIcon(_ locationName: String, symbolName: String)
    func didSelectQuit()
}

/// Manages the visual representation and interactive menus in the macOS menu bar.
final class TrayView {

    let statusItem: NSStatusItem
    weak var delegate: TrayViewDelegate?

    init() {
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    }

    /// Configures mouse event listeners on the status bar button.
    func configureButton(target: AnyObject, action: Selector) {
        guard let button = statusItem.button else { return }
        button.target = target
        button.action = action
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    /// Updates the status bar icon, color, and title based on the active location.
    func updateAppearance(for location: NetworkLocation) {
        guard let button = statusItem.button else { return }

        if let image = NSImage(systemSymbolName: location.symbolName, accessibilityDescription: location.name) {
            let config = NSImage.SymbolConfiguration(paletteColors: [location.indicatorColor])
            button.image = image.withSymbolConfiguration(config)
        }

        let attributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: location.indicatorColor,
            .font: NSFont.systemFont(ofSize: 12, weight: .semibold)
        ]
        button.attributedTitle = NSAttributedString(string: " \(location.name)", attributes: attributes)
    }

    /// Builds and displays the main menu on left-click.
    func showMainMenu(
        locations: [NetworkLocation],
        currentLocation: NetworkLocation,
        settings: AppSettings
    ) {
        let menu = NSMenu()

        // Section 1: Dynamic List of Discovered Locations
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

        // Section 2: Settings Submenu
        let settingsItem = NSMenuItem(title: "Settings", action: nil, keyEquivalent: "")
        settingsItem.image = NSImage(systemSymbolName: "gearshape", accessibilityDescription: "Settings")
        settingsItem.submenu = buildSettingsSubmenu(locations: locations, settings: settings)
        menu.addItem(settingsItem)

        menu.addItem(NSMenuItem.separator())

        // Section 3: Quit
        let quitItem = NSMenuItem(title: "Quit LocationTray", action: #selector(handleQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    /// Builds the nested Settings submenu for startup, quick-toggle pair, and appearance.
    private func buildSettingsSubmenu(locations: [NetworkLocation], settings: AppSettings) -> NSMenu {
        let submenu = NSMenu()

        // 1. Launch at Login
        let launchItem = NSMenuItem(title: "Launch at Login", action: #selector(handleLaunchAtLogin), keyEquivalent: "")
        launchItem.target = self
        launchItem.state = settings.isLaunchAtLoginEnabled ? .on : .off
        submenu.addItem(launchItem)

        submenu.addItem(NSMenuItem.separator())

        // 2. Right-Click Quick-Toggle Slot 1
        let primaryToggleMenu = NSMenu()
        let activePrimary = settings.primaryToggleLocation ?? locations.first?.name
        for loc in locations {
            let item = NSMenuItem(title: loc.name, action: #selector(handlePrimaryToggleSelect(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = loc.name
            item.state = (loc.name == activePrimary) ? .on : .off
            primaryToggleMenu.addItem(item)
        }
        let primaryItem = NSMenuItem(title: "Right-Click Toggle: 1st Location", action: nil, keyEquivalent: "")
        primaryItem.submenu = primaryToggleMenu
        submenu.addItem(primaryItem)

        // 3. Right-Click Quick-Toggle Slot 2
        let secondaryToggleMenu = NSMenu()
        let activeSecondary = settings.secondaryToggleLocation ?? (locations.count > 1 ? locations[1].name : nil)
        for loc in locations {
            let item = NSMenuItem(title: loc.name, action: #selector(handleSecondaryToggleSelect(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = loc.name
            item.state = (loc.name == activeSecondary) ? .on : .off
            secondaryToggleMenu.addItem(item)
        }
        let secondaryItem = NSMenuItem(title: "Right-Click Toggle: 2nd Location", action: nil, keyEquivalent: "")
        secondaryItem.submenu = secondaryToggleMenu
        submenu.addItem(secondaryItem)

        submenu.addItem(NSMenuItem.separator())

        // 4. Appearance Customization per Location
        let appearanceMenu = NSMenu()
        for loc in locations {
            let locSubmenu = NSMenu()

            // Color options
            let colorHeader = NSMenuItem(title: "Color", action: nil, keyEquivalent: "")
            colorHeader.isEnabled = false
            locSubmenu.addItem(colorHeader)

            for colorOpt in LocationColorOption.allCases {
                let cItem = NSMenuItem(title: colorOpt.displayName, action: #selector(handleColorChange(_:)), keyEquivalent: "")
                cItem.target = self
                cItem.representedObject = ["location": loc.name, "color": colorOpt.rawValue]
                cItem.state = (loc.colorHex == colorOpt.rawValue) ? .on : .off
                locSubmenu.addItem(cItem)
            }

            locSubmenu.addItem(NSMenuItem.separator())

            // Icon options
            let iconHeader = NSMenuItem(title: "Icon", action: nil, keyEquivalent: "")
            iconHeader.isEnabled = false
            locSubmenu.addItem(iconHeader)

            for iconOpt in LocationIconOption.allCases {
                let iItem = NSMenuItem(title: iconOpt.displayName, action: #selector(handleIconChange(_:)), keyEquivalent: "")
                iItem.target = self
                iItem.representedObject = ["location": loc.name, "icon": iconOpt.rawValue]
                iItem.image = NSImage(systemSymbolName: iconOpt.rawValue, accessibilityDescription: nil)
                iItem.state = (loc.symbolName == iconOpt.rawValue) ? .on : .off
                locSubmenu.addItem(iItem)
            }

            let locItem = NSMenuItem(title: loc.name, action: nil, keyEquivalent: "")
            locItem.submenu = locSubmenu
            appearanceMenu.addItem(locItem)
        }

        let appearanceItem = NSMenuItem(title: "Customize Colors & Icons", action: nil, keyEquivalent: "")
        appearanceItem.submenu = appearanceMenu
        submenu.addItem(appearanceItem)

        return submenu
    }

    // MARK: - Objective-C Action Forwarders

    @objc private func handleLocationSelect(_ sender: NSMenuItem) {
        guard let name = sender.representedObject as? String else { return }
        delegate?.didSelectLocation(name)
    }

    @objc private func handleLaunchAtLogin() {
        delegate?.didToggleLaunchAtLogin()
    }

    @objc private func handlePrimaryToggleSelect(_ sender: NSMenuItem) {
        guard let name = sender.representedObject as? String else { return }
        delegate?.didSelectPrimaryToggle(name)
    }

    @objc private func handleSecondaryToggleSelect(_ sender: NSMenuItem) {
        guard let name = sender.representedObject as? String else { return }
        delegate?.didSelectSecondaryToggle(name)
    }

    @objc private func handleColorChange(_ sender: NSMenuItem) {
        guard let payload = sender.representedObject as? [String: String],
              let name = payload["location"],
              let color = payload["color"] else { return }
        delegate?.didChangeLocationColor(name, colorHex: color)
    }

    @objc private func handleIconChange(_ sender: NSMenuItem) {
        guard let payload = sender.representedObject as? [String: String],
              let name = payload["location"],
              let icon = payload["icon"] else { return }
        delegate?.didChangeLocationIcon(name, symbolName: icon)
    }

    @objc private func handleQuit() {
        delegate?.didSelectQuit()
    }
}
