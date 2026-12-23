import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

struct WidgetSnapshot: Codable, Equatable, Sendable {
    var milestones: [TrackedMilestone]
    var selectedID: UUID?
    var displayFormat: DisplayFormat
    var customFormat: String
    var updatedAt: Date

    var selectedMilestone: TrackedMilestone? {
        if let selectedID, let match = milestones.first(where: { $0.id == selectedID }) {
            return match
        }
        return milestones.first
    }

    static let empty = WidgetSnapshot(
        milestones: [],
        selectedID: nil,
        displayFormat: .monthsDaysTotal,
        customFormat: "{months}M {days}D ({total_days})",
        updatedAt: Date()
    )
}

enum WidgetSnapshotStore {
    static let widgetBundleID = "com.neil.milestones.widgets"

    static var userDirectoryURL: URL {
        realHomeDirectory
            .appendingPathComponent("Library/Application Support/Milestones", isDirectory: true)
    }

    static var sharedDirectoryURL: URL {
        URL(fileURLWithPath: "/Users/Shared/Milestones", isDirectory: true)
    }

    static var widgetContainerDirectoryURL: URL {
        realHomeDirectory
            .appendingPathComponent(
                "Library/Containers/\(widgetBundleID)/Data/Library/Application Support/Milestones",
                isDirectory: true
            )
    }

    static var processDirectoryURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent("Milestones", isDirectory: true)
    }

    static var fileURL: URL {
        userDirectoryURL.appendingPathComponent("snapshot.json")
    }

    static func save(_ snapshot: WidgetSnapshot) {
        let data: Data
        do {
            data = try JSONEncoder().encode(snapshot)
        } catch {
            return
        }

        for directory in writeDirectories {
            write(data, to: directory)
        }
    }

    static func load() -> WidgetSnapshot {
        let snapshots = readDirectories.compactMap(readSnapshot(from:))
        return snapshots.max(by: { $0.updatedAt < $1.updatedAt }) ?? .empty
    }

    static func reloadTimelines() {
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    private static var realHomeDirectory: URL {
        if let pw = getpwuid(getuid()) {
            return URL(fileURLWithPath: String(cString: pw.pointee.pw_dir), isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser
    }

    private static var writeDirectories: [URL] {
        [userDirectoryURL, processDirectoryURL, widgetContainerDirectoryURL, sharedDirectoryURL]
    }

    private static var readDirectories: [URL] {
        [processDirectoryURL, userDirectoryURL, widgetContainerDirectoryURL, sharedDirectoryURL]
    }

    private static func write(_ data: Data, to directory: URL) {
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try data.write(to: directory.appendingPathComponent("snapshot.json"), options: .atomic)
        } catch {
            // Widgets fall back to another snapshot location if this write is blocked.
        }
    }

    private static func readSnapshot(from directory: URL) -> WidgetSnapshot? {
        let url = directory.appendingPathComponent("snapshot.json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }
}
