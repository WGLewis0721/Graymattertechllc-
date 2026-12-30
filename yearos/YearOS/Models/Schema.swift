import Foundation
import SwiftData

/// Version 1 of the stored data.
///
/// To change the data model safely (for example from a coding agent):
/// - Adding a property with a default value needs no migration.
/// - Renaming, removing or changing the type of a property needs a new
///   `SchemaV2` (copy the models into it), a `MigrationStage`, and an entry
///   in `YearOSMigrationPlan.schemas`. Never edit V1 in place once real data
///   exists, or saved plans won't open.
enum SchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [
            YearPlan.self, Goal.self, GoalProgressEntry.self, Objective.self, WeeklyPriority.self,
            DailyAction.self, BudgetItem.self, FundingSource.self, Review.self, DailyNote.self,
            PromptAnswer.self, Attachment.self
        ]
    }
}

enum YearOSMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}
