import Cocoa

// Keep a strong global reference to the controller because NSApplication.delegate is weak
private let app = NSApplication.shared
private let controller = TrayController()

app.delegate = controller
app.setActivationPolicy(.accessory)
app.run()
