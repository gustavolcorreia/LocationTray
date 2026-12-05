import Cocoa

/// Manages the visual representation and menu UI in the macOS menu bar.
final class TrayView {

    let statusItem: NSStatusItem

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
    func updateAppearance(for location: NetworkLocation?) {
        guard let button = statusItem.button else { return }

        let activeLocation = location ?? .automatic
        let titleText = " \(activeLocation.shortTitle)"

        // Configure tinted SF Symbol icon
        if let image = NSImage(systemSymbolName: activeLocation.symbolName, accessibilityDescription: activeLocation.rawValue) {
            let config = NSImage.SymbolConfiguration(paletteColors: [activeLocation.indicatorColor])
            button.image = image.withSymbolConfiguration(config)
        }

        // Configure colored attributed title
        let attributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: activeLocation.indicatorColor,
            .font: NSFont.systemFont(ofSize: 12, weight: .semibold)
        ]
        button.attributedTitle = NSAttributedString(string: titleText, attributes: attributes)
    }

    /// Displays the context menu on right-click with all available locations and quit option.
    func showContextMenu(currentLocation: NetworkLocation?, target: AnyObject, selectAction: Selector, quitAction: Selector) {
        let menu = NSMenu()

        let headerItem = NSMenuItem(title: "Network Locations", action: nil, keyEquivalent: "")
        headerItem.isEnabled = false
        menu.addItem(headerItem)
        menu.addItem(NSMenuItem.separator())

        for location in NetworkLocation.allCases {
            let item = NSMenuItem(title: location.rawValue, action: selectAction, keyEquivalent: "")
            item.target = target
            item.representedObject = location
            item.state = (location == currentLocation) ? .on : .off
            menu.addItem(item)
        }

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Quit LocationTray", action: quitAction, keyEquivalent: "q")
        quitItem.target = target
        menu.addItem(quitItem)

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }
}
