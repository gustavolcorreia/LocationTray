import Cocoa

let iconsetPath = "AppIcon.iconset"
let fm = FileManager.default
try? fm.removeItem(atPath: iconsetPath)
try fm.createDirectory(atPath: iconsetPath, withIntermediateDirectories: true)

let sizes: [(name: String, px: Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for item in sizes {
    let size = CGFloat(item.px)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: item.px,
        pixelsHigh: item.px,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let rect = NSRect(x: 0, y: 0, width: size, height: size)
    let inset = size * 0.08
    let iconRect = rect.insetBy(dx: inset, dy: inset)
    let cornerRadius = iconRect.width * 0.225

    // Background squircle with macOS system blue gradient
    let path = NSBezierPath(roundedRect: iconRect, xRadius: cornerRadius, yRadius: cornerRadius)
    let gradient = NSGradient(
        starting: NSColor(calibratedRed: 0.04, green: 0.52, blue: 1.0, alpha: 1.0),
        ending: NSColor(calibratedRed: 0.0, green: 0.30, blue: 0.78, alpha: 1.0)
    )!
    gradient.draw(in: path, angle: -90)

    // White SF Symbol overlay
    if let symbol = NSImage(systemSymbolName: "network", accessibilityDescription: nil) {
        let config = NSImage.SymbolConfiguration(pointSize: iconRect.width * 0.52, weight: .semibold)
            .applying(NSImage.SymbolConfiguration(paletteColors: [.white]))
        if let configuredSymbol = symbol.withSymbolConfiguration(config) {
            let symSize = configuredSymbol.size
            let symRect = NSRect(
                x: (size - symSize.width) / 2.0,
                y: (size - symSize.height) / 2.0,
                width: symSize.width,
                height: symSize.height
            )
            configuredSymbol.draw(in: symRect)
        }
    }

    NSGraphicsContext.restoreGraphicsState()

    if let pngData = rep.representation(using: .png, properties: [:]) {
        let fileURL = URL(fileURLWithPath: "\(iconsetPath)/\(item.name)")
        try pngData.write(to: fileURL)
    }
}
