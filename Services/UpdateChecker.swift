import Cocoa

/// Data model representing the remote `version.json` manifest.
struct RemoteReleaseInfo: Decodable {
    let version: String
    let build: Int
    let releaseNotes: String?
    let downloadUrl: String
}

/// Checks for application updates natively using `URLSession` and presents `NSAlert` dialogs.
final class UpdateChecker {

    /// Endpoint pointing to the hosted `version.json` file.
    private let manifestURL: URL

    init(manifestURLString: String = "https://raw.githubusercontent.com/gustavolcorreia/LocationTray/main/version.json") {
        self.manifestURL = URL(string: manifestURLString)!
    }

    /// Reads `CFBundleShortVersionString` from the running `.app` bundle.
    var currentMarketingVersion: String {
        return Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.0.0"
    }

    /// Reads `CFBundleVersion` from the running `.app` bundle.
    var currentBuildNumber: Int {
        let buildString = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0"
        return Int(buildString) ?? 0
    }

    /// Fetches `version.json` asynchronously and compares it against the local version.
    /// - Parameter userInitiated: When `true`, alerts the user even if up to date or on network failure.
    func checkForUpdates(userInitiated: Bool) {
        var request = URLRequest(url: manifestURL)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 10

        URLSession.shared.dataTask(with: request) { [weak self] data, _, error in
            guard let self = self else { return }

            if let error = error {
                if userInitiated {
                    DispatchQueue.main.async {
                        self.presentErrorAlert(message: error.localizedDescription)
                    }
                }
                return
            }

            guard let data = data,
                  let remote = try? JSONDecoder().decode(RemoteReleaseInfo.self, from: data) else {
                if userInitiated {
                    DispatchQueue.main.async {
                        self.presentErrorAlert(message: "Unable to parse remote version manifest.")
                    }
                }
                return
            }

            let updateAvailable = self.isRemoteVersionNewer(remote: remote.version, local: self.currentMarketingVersion)

            DispatchQueue.main.async {
                if updateAvailable {
                    self.presentUpdateAvailableAlert(remote: remote)
                } else if userInitiated {
                    self.presentUpToDateAlert()
                }
            }
        }.resume()
    }

    /// Performs a strict numeric SemVer (`MAJOR.MINOR.PATCH`) comparison.
    private func isRemoteVersionNewer(remote: String, local: String) -> Bool {
        let remoteCore = remote.split(separator: "-").first ?? Substring(remote)
        let localCore = local.split(separator: "-").first ?? Substring(local)

        let remoteParts = remoteCore.split(separator: ".").compactMap { Int($0) }
        let localParts = localCore.split(separator: ".").compactMap { Int($0) }

        let maxCount = max(remoteParts.count, localParts.count)
        for index in 0..<maxCount {
            let rVal = index < remoteParts.count ? remoteParts[index] : 0
            let lVal = index < localParts.count ? localParts[index] : 0
            if rVal > lVal { return true }
            if rVal < lVal { return false }
        }
        return false
    }

    // MARK: - Native NSAlert Presentations

    private func presentUpdateAvailableAlert(remote: RemoteReleaseInfo) {
        NSApp.activate(ignoringOtherApps: true)

        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = "A New Version of LocationTray is Available!"

        var info = "Current version: v\(currentMarketingVersion) (Build \(currentBuildNumber))\n"
        info += "Latest version: v\(remote.version) (Build \(remote.build))"
        if let notes = remote.releaseNotes, !notes.isEmpty {
            info += "\n\nRelease Notes:\n\(notes)"
        }
        alert.informativeText = info

        alert.addButton(withTitle: "Download Update")
        alert.addButton(withTitle: "Later")

        if alert.runModal() == .alertFirstButtonReturn,
           let url = URL(string: remote.downloadUrl) {
            NSWorkspace.shared.open(url)
        }
    }

    private func presentUpToDateAlert() {
        NSApp.activate(ignoringOtherApps: true)

        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = "You’re Up to Date!"
        alert.informativeText = "LocationTray v\(currentMarketingVersion) (Build \(currentBuildNumber)) is currently the newest version available."
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    private func presentErrorAlert(message: String) {
        NSApp.activate(ignoringOtherApps: true)

        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Update Check Failed"
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}
