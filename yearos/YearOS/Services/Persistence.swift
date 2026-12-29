import Foundation
import SwiftData

/// Creates the SwiftData container. The store lives in the app's own
/// Application Support folder. iCloud sync is opt-in (Settings → Data) and
/// needs the app to be signed with an Apple Developer team that has the
/// iCloud capability; if that fails, the app falls back to the local store
/// and says why, rather than refusing to open.
@MainActor
enum Persistence {
    struct Outcome {
        var container: ModelContainer
        /// Plain-English note for the user when something didn't go as configured.
        var notice: String?
        var isInMemory: Bool
        var isSyncing: Bool
    }

    static var schema: Schema { Schema(versionedSchema: SchemaV1.self) }

    static var storeURL: URL {
        let folder = URL.applicationSupportDirectory.appendingPathComponent("YearOS", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("YearOS.store")
    }

    static func makeContainer(inMemory: Bool, cloudSync: Bool) -> Outcome {
        if inMemory {
            return Outcome(container: inMemoryContainer(), notice: nil, isInMemory: true, isSyncing: false)
        }
        if cloudSync {
            do {
                let config = ModelConfiguration(schema: schema, url: storeURL, cloudKitDatabase: .automatic)
                let container = try ModelContainer(for: schema, migrationPlan: YearOSMigrationPlan.self, configurations: config)
                return Outcome(container: container, notice: nil, isInMemory: false, isSyncing: true)
            } catch {
                let local = makeContainer(inMemory: false, cloudSync: false)
                return Outcome(
                    container: local.container,
                    notice: "iCloud sync couldn't start, so your plan is stored on this Mac only. iCloud needs the app signed with an Apple Developer team that has the iCloud capability (see README). Details: \(error.localizedDescription)",
                    isInMemory: local.isInMemory,
                    isSyncing: false
                )
            }
        }
        do {
            let config = ModelConfiguration(schema: schema, url: storeURL, cloudKitDatabase: .none)
            let container = try ModelContainer(for: schema, migrationPlan: YearOSMigrationPlan.self, configurations: config)
            return Outcome(container: container, notice: nil, isInMemory: false, isSyncing: false)
        } catch {
            return Outcome(
                container: inMemoryContainer(),
                notice: "Your saved plan couldn't be opened, so this window is using a temporary plan that won't be saved. Nothing on disk was changed. The data file is at \(storeURL.path). Details: \(error.localizedDescription)",
                isInMemory: true,
                isSyncing: false
            )
        }
    }

    static func inMemoryContainer() -> ModelContainer {
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, groupContainer: .none, cloudKitDatabase: .none)
        do {
            return try ModelContainer(for: schema, configurations: config)
        } catch {
            fatalError("An in-memory SwiftData store could not be created: \(error)")
        }
    }
}
