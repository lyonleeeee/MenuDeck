import Foundation

/// 仓库地址集中在这里：GitHub 仓库建好后，只改 owner/repo 两行即可
enum AppInfo {
    static let repoOwner = "lyonleeeee"
    static let repoName  = "MenuDeck"

    static var repoURL: URL? { URL(string: "https://github.com/\(repoOwner)/\(repoName)") }
    static var releasesURL: URL? { URL(string: "https://github.com/\(repoOwner)/\(repoName)/releases/latest") }
    static var issuesURL: URL? { URL(string: "https://github.com/\(repoOwner)/\(repoName)/issues/new") }

    static var version: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0" }
    static var build: String { Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1" }
    static var versionText: String { "\(version) (\(build))" }
}
