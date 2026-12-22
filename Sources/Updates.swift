import Foundation

/// Tells the tray when a newer release is out, and where the script that installs it is.
enum Updates {
    static let currentVersion = "1.0.2"
    static let latestRelease = URL(string: "https://github.com/LuminiteTime/no-vpn-no-claude/releases/latest")!
    /// Root-owned, put there by the installer. Terminal runs it, so the update outlives the tray it restarts.
    static let updater = URL(fileURLWithPath: "/Library/Application Support/NoVpnNoClaude/update.command")

    /// `page` is where GitHub redirects `latestRelease`: `…/releases/tag/v1.2.3`, or `…/releases` when there is none.
    static func newerVersion(at page: URL, than current: String = currentVersion) -> String? {
        let tag = page.lastPathComponent
        guard tag.hasPrefix("v"), let latest = numbers(String(tag.dropFirst())), let installed = numbers(current),
              installed.lexicographicallyPrecedes(latest) else { return nil }
        return String(tag.dropFirst())
    }

    private static func numbers(_ version: String) -> [Int]? {
        let parts = version.split(separator: ".", omittingEmptySubsequences: false)
        let numbers = parts.compactMap { Int($0) }
        return parts.count == 3 && numbers.count == 3 ? numbers : nil
    }
}

/// Asks GitHub once a day, or hourly while it cannot be reached.
final class UpdateChecker {
    private static let interval: TimeInterval = 24 * 3600
    private static let retryInterval: TimeInterval = 3600

    private(set) var newerVersion: String?
    private var nextCheck = Date.distantPast

    /// Called from the main thread; the answer lands there too.
    func checkIfDue(now: Date) {
        guard now >= nextCheck else { return }
        nextCheck = now + UpdateChecker.retryInterval
        var request = URLRequest(url: Updates.latestRelease, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.httpMethod = "HEAD"
        request.setValue("no-vpn-no-claude", forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: request) { _, response, _ in
            guard let response = response as? HTTPURLResponse, response.statusCode == 200, let page = response.url else { return }
            DispatchQueue.main.async { [weak self] in
                self?.newerVersion = Updates.newerVersion(at: page)
                self?.nextCheck = now + UpdateChecker.interval
            }
        }.resume()
    }
}
