import Cocoa
import Carbon

/// Delegate protocol to notify `TrayController` when settings, appearance, or hotkeys change.
protocol SettingsWindowDelegate: AnyObject {
    func settingsDidUpdateAppearance()
    func settingsDidUpdateHotkey()
}

/// Native macOS window controller implementing the Settings / Config wireframe.
final class SettingsWindowController: NSWindowController, NSTableViewDataSource, NSTableViewDelegate, NSTextFieldDelegate {
    
    weak var settingsDelegate: SettingsWindowDelegate?
    
    private let settings: AppSettings
    private let locationManager: NetworkLocationManager
    private var locations: [NetworkLocation] = []
    private var isRecordingHotkey = false
    private var keyMonitor: Any?
    
    // UI Controls
    private let iconPopup = NSPopUpButton()
    private let colorPopup = NSPopUpButton()
    private let aliasField = NSTextField()
    private let tableView = NSTableView()
    private let launchAtLoginCheckbox = NSButton(checkboxWithTitle: "Launch at Login", target: nil, action: nil)
    private let hotkeyCheckbox = NSButton(checkboxWithTitle: "Global Quick-Toggle Hotkey:", target: nil, action: nil)
    private let recordHotkeyButton = NSButton(title: "", target: nil, action: nil)
    
    init(settings: AppSettings, locationManager: NetworkLocationManager) {
        self.settings = settings
        self.locationManager = locationManager
        
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 430),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Settings / Config"
        window.center()
        window.isReleasedWhenClosed = false
        
        super.init(window: window)
        setupUI()
        reloadData()
    }
    
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    deinit {
        stopRecordingHotkey()
    }
    
    /// Presents the settings window in front of other applications.
    func showWindowAndFocus() {
        stopRecordingHotkey()
        reloadData()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
    
    /// Builds the layout: Top customization bar, Center locations table, Bottom startup & hotkey controls.
    private func setupUI() {
        guard let contentView = window?.contentView else { return }
        
        // 1. Top Bar: ICON | COLOR | SHORT ALIAS
        let iconLabel = makeHeaderLabel("ICON")
        for iconOpt in LocationIconOption.allCases {
            iconPopup.addItem(withTitle: iconOpt.displayName)
            iconPopup.lastItem?.representedObject = iconOpt.rawValue
            iconPopup.lastItem?.image = NSImage(systemSymbolName: iconOpt.rawValue, accessibilityDescription: nil)
        }
        iconPopup.target = self
        iconPopup.action = #selector(handleIconChanged(_:))
        
        let iconStack = NSStackView(views: [iconLabel, iconPopup])
        iconStack.orientation = .vertical
        iconStack.alignment = .leading
        iconStack.spacing = 4
        
        let colorLabel = makeHeaderLabel("COLOR")
        for colorOpt in LocationColorOption.allCases {
            colorPopup.addItem(withTitle: colorOpt.displayName)
            colorPopup.lastItem?.representedObject = colorOpt.rawValue
        }
        colorPopup.target = self
        colorPopup.action = #selector(handleColorChanged(_:))
        
        let colorStack = NSStackView(views: [colorLabel, colorPopup])
        colorStack.orientation = .vertical
        colorStack.alignment = .leading
        colorStack.spacing = 4
        
        let aliasLabel = makeHeaderLabel("SHORT ALIAS (OPTIONAL)")
        aliasField.placeholderString = "e.g. IP + DNS"
        aliasField.delegate = self
        
        let aliasStack = NSStackView(views: [aliasLabel, aliasField])
        aliasStack.orientation = .vertical
        aliasStack.alignment = .leading
        aliasStack.spacing = 4
        
        let topControlsStack = NSStackView(views: [iconStack, colorStack, aliasStack])
        topControlsStack.orientation = .horizontal
        topControlsStack.distribution = .fillEqually
        topControlsStack.spacing = 12
        
        // 2. Center Table: ICON | NAME | 2-SLOT TOGGLE
        let iconColumn = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("IconColumn"))
        iconColumn.title = "ICON"
        iconColumn.width = 45
        
        let nameColumn = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("NameColumn"))
        nameColumn.title = "NAME"
        nameColumn.width = 300
        
        let toggleColumn = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("ToggleColumn"))
        toggleColumn.title = "2-SLOT TOGGLE"
        toggleColumn.width = 115
        
        tableView.addTableColumn(iconColumn)
        tableView.addTableColumn(nameColumn)
        tableView.addTableColumn(toggleColumn)
        tableView.dataSource = self
        tableView.delegate = self
        tableView.rowHeight = 28
        tableView.usesAlternatingRowBackgroundColors = true
        
        let scrollView = NSScrollView()
        scrollView.documentView = tableView
        scrollView.hasVerticalScroller = true
        scrollView.borderType = .bezelBorder
        
        // 3. Bottom Bar: Global Hotkey Recorder & Launch at Login
        hotkeyCheckbox.target = self
        hotkeyCheckbox.action = #selector(handleHotkeyToggled(_:))
        hotkeyCheckbox.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        
        recordHotkeyButton.bezelStyle = .rounded
        recordHotkeyButton.target = self
        recordHotkeyButton.action = #selector(handleRecordHotkeyClicked)
        
        let hotkeyRow = NSStackView(views: [hotkeyCheckbox, recordHotkeyButton])
        hotkeyRow.orientation = .horizontal
        hotkeyRow.spacing = 8
        
        launchAtLoginCheckbox.target = self
        launchAtLoginCheckbox.action = #selector(handleLaunchAtLoginToggled(_:))
        launchAtLoginCheckbox.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        
        let mainStack = NSStackView(views: [topControlsStack, scrollView, hotkeyRow, launchAtLoginCheckbox])
        mainStack.orientation = .vertical
        mainStack.alignment = .leading
        mainStack.spacing = 12
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        
        contentView.addSubview(mainStack)
        
        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 16),
            mainStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            mainStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            mainStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -16),
            topControlsStack.widthAnchor.constraint(equalTo: mainStack.widthAnchor),
            scrollView.widthAnchor.constraint(equalTo: mainStack.widthAnchor)
        ])
    }
    
    private func makeHeaderLabel(_ text: String) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = NSFont.systemFont(ofSize: 10, weight: .bold)
        label.textColor = .secondaryLabelColor
        return label
    }
    
    private func reloadData() {
        let previousSelection = tableView.selectedRow
        locations = locationManager.getAllLocations()
        tableView.reloadData()
        
        if !locations.isEmpty {
            let targetRow = (previousSelection >= 0 && previousSelection < locations.count) ? previousSelection : 0
            tableView.selectRowIndexes(IndexSet(integer: targetRow), byExtendingSelection: false)
            syncControlsWithSelectedRow()
        }
        
        launchAtLoginCheckbox.state = settings.isLaunchAtLoginEnabled ? .on : .off
        
        let hk = settings.hotkeyConfig
        hotkeyCheckbox.state = hk.isEnabled ? .on : .off
        recordHotkeyButton.isEnabled = hk.isEnabled
        recordHotkeyButton.title = hk.displayString
    }
    
    private func syncControlsWithSelectedRow() {
        let row = tableView.selectedRow
        guard row >= 0 && row < locations.count else {
            iconPopup.isEnabled = false
            colorPopup.isEnabled = false
            aliasField.isEnabled = false
            return
        }
        
        iconPopup.isEnabled = true
        colorPopup.isEnabled = true
        aliasField.isEnabled = true
        let selected = locations[row]
        
        if let iconIndex = LocationIconOption.allCases.firstIndex(where: { $0.rawValue == selected.symbolName }) {
            iconPopup.selectItem(at: iconIndex)
        }
        if let colorIndex = LocationColorOption.allCases.firstIndex(where: { $0.rawValue == selected.colorHex }) {
            colorPopup.selectItem(at: colorIndex)
        }
        aliasField.stringValue = selected.alias
    }
    
    // MARK: - Hotkey Recorder
    
    @objc private func handleHotkeyToggled(_ sender: NSButton) {
        stopRecordingHotkey()
        var hk = settings.hotkeyConfig
        hk.isEnabled = (sender.state == .on)
        settings.hotkeyConfig = hk
        recordHotkeyButton.isEnabled = hk.isEnabled
        settingsDelegate?.settingsDidUpdateHotkey()
    }
    
    @objc private func handleRecordHotkeyClicked() {
        if isRecordingHotkey {
            stopRecordingHotkey()
            recordHotkeyButton.title = settings.hotkeyConfig.displayString
            return
        }
        
        isRecordingHotkey = true
        recordHotkeyButton.title = "Press shortcut..."
        
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self, self.isRecordingHotkey else { return event }
            
            // Escape cancels recording
            if event.keyCode == 53 {
                self.stopRecordingHotkey()
                self.recordHotkeyButton.title = self.settings.hotkeyConfig.displayString
                return nil
            }
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            var carbonMods: UInt32 = 0
            if flags.contains(.control) { carbonMods |= UInt32(controlKey) }
            if flags.contains(.option) { carbonMods |= UInt32(optionKey) }
            if flags.contains(.shift) { carbonMods |= UInt32(shiftKey) }
            if flags.contains(.command) { carbonMods |= UInt32(cmdKey) }
            // Require at least one modifier key (Control, Option, Shift, or Command)
            guard carbonMods != 0 else { return nil }
            var updated = self.settings.hotkeyConfig
            updated.keyCode = UInt32(event.keyCode)
            updated.modifiers = carbonMods
            self.settings.hotkeyConfig = updated
            self.stopRecordingHotkey()
            self.recordHotkeyButton.title = updated.displayString
            self.settingsDelegate?.settingsDidUpdateHotkey()
            return nil
        }
    }
    private func stopRecordingHotkey() {
        isRecordingHotkey = false
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
            keyMonitor = nil
        }
    }
    // MARK: - Other Actions
    @objc private func handleIconChanged(_ sender: NSPopUpButton) {
        let row = tableView.selectedRow
        guard row >= 0 && row < locations.count,
              let symbolName = sender.selectedItem?.representedObject as? String else { return }
        settings.updateStyle(for: locations[row].name, symbolName: symbolName)
        reloadData()
        settingsDelegate?.settingsDidUpdateAppearance()
    }
    @objc private func handleColorChanged(_ sender: NSPopUpButton) {
        let row = tableView.selectedRow
        guard row >= 0 && row < locations.count,
              let colorHex = sender.selectedItem?.representedObject as? String else { return }
        settings.updateStyle(for: locations[row].name, colorHex: colorHex)
        reloadData()
        settingsDelegate?.settingsDidUpdateAppearance()
    }
    func controlTextDidChange(_ obj: Notification) {
        let row = tableView.selectedRow
        guard row >= 0 && row < locations.count else { return }
        settings.updateStyle(for: locations[row].name, alias: aliasField.stringValue)
        locations[row].alias = aliasField.stringValue
        tableView.reloadData(forRowIndexes: IndexSet(integer: row), columnIndexes: IndexSet(integer: 1))
        settingsDelegate?.settingsDidUpdateAppearance()
    }
    @objc private func handleQuickToggleCheckbox(_ sender: NSButton) {
        let row = sender.tag
        guard row >= 0 && row < locations.count else { return }
        settings.toggleQuickSlot(for: locations[row].name)
        tableView.reloadData()
    }
    @objc private func handleLaunchAtLoginToggled(_ sender: NSButton) {
        settings.isLaunchAtLoginEnabled = (sender.state == .on)
    }
    // MARK: - NSTableViewDataSource & NSTableViewDelegate
    func numberOfRows(in tableView: NSTableView) -> Int {
        return locations.count
    }
    func tableViewSelectionDidChange(_ notification: Notification) {
        syncControlsWithSelectedRow()
    }
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let location = locations[row]
        let identifier = tableColumn?.identifier ?? NSUserInterfaceItemIdentifier("")
        if identifier.rawValue == "IconColumn" {
            let imageView = NSImageView()
            if let image = NSImage(systemSymbolName: location.symbolName, accessibilityDescription: nil) {
                let config = NSImage.SymbolConfiguration(paletteColors: [location.indicatorColor])
                imageView.image = image.withSymbolConfiguration(config)
            }
            return imageView
        } else if identifier.rawValue == "NameColumn" {
            let display = location.alias.isEmpty ? location.name : "\(location.name) (\(location.alias))"
            let textField = NSTextField(labelWithString: display)
            textField.font = NSFont.systemFont(ofSize: 13)
            textField.textColor = location.indicatorColor
            return textField
        } else if identifier.rawValue == "ToggleColumn" {
            let checkbox = NSButton(checkboxWithTitle: "Active", target: self, action: #selector(handleQuickToggleCheckbox(_:)))
            checkbox.tag = row
            checkbox.isEnabled = locations.count >= 2
            checkbox.state = settings.quickToggleLocations.contains(location.name) ? .on : .off
            return checkbox
        }
        return nil
    }
}
