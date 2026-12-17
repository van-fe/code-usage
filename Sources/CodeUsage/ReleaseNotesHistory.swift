import Foundation

struct ReleaseNotesHistory {
    let version: String
    let defaults: UserDefaults

    private var key: String { "releaseNotes.viewed." + version }
    var isUnread: Bool { version != "—" && !defaults.bool(forKey: key) }

    func markViewed() {
        defaults.set(true, forKey: key)
    }
}
