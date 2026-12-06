import Cocoa

/// Native macOS About window displaying application icon, SemVer version, build, and repository metadata.
final class AboutWindowController: NSWindowController {

    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 340, height: 270),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "About LocationTray"
        window.center()
        window.isReleasedWhenClosed = false

        super.init(window: window)
        setupUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func showWindowAndFocus() {
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func setupUI() {
        guard let contentView = window?.contentView else { return }

        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.3.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "13"

        // Load custom AppIcon.icns directly from Resources bundle
        let iconView = NSImageView()
        if let customIcon = Bundle.main.image(forResource: NSImage.Name("AppIcon")) {
            iconView.image = customIcon
        } else {
            iconView.image = NSApp.applicationIconImage
        }
        iconView.imageScaling = .scaleProportionallyUpOrDown
        iconView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            iconView.widthAnchor.constraint(equalToConstant: 72),
            iconView.heightAnchor.constraint(equalToConstant: 72)
        ])

        // App Name
        let titleLabel = NSTextField(labelWithString: "LocationTray")
        titleLabel.font = NSFont.systemFont(ofSize: 18, weight: .bold)

        // Version & Build
        let versionLabel = NSTextField(labelWithString: "Version \(version) (Build \(build))")
        versionLabel.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        versionLabel.textColor = .secondaryLabelColor

        // Description
        let descLabel = NSTextField(wrappingLabelWithString: "Native macOS menu bar utility to monitor and switch Network Locations effortlessly.")
        descLabel.alignment = .center
        descLabel.font = NSFont.systemFont(ofSize: 12)

        // License & Copyright
        let copyrightLabel = NSTextField(labelWithString: "MIT License • © 2026 Gustavo Correia")
        copyrightLabel.font = NSFont.systemFont(ofSize: 11)
        copyrightLabel.textColor = .tertiaryLabelColor

        // GitHub Button
        let repoButton = NSButton(title: "View on GitHub", target: self, action: #selector(openRepository))
        repoButton.bezelStyle = .rounded

        let stack = NSStackView(views: [iconView, titleLabel, versionLabel, descLabel, copyrightLabel, repoButton])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 8
        stack.setCustomSpacing(12, after: versionLabel)
        stack.setCustomSpacing(14, after: copyrightLabel)
        stack.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -20)
        ])
    }

    @objc private func openRepository() {
        let repoURL = "https://github.com/gustavolcorreia/LocationTray"
        if let url = URL(string: repoURL) {
            NSWorkspace.shared.open(url)
        }
    }
}
