import Cocoa

// Application entry point
let app = NSApplication.shared
let controller = TrayController()
app.delegate = controller
app.setActivationPolicy(.accessory)
app.run()
