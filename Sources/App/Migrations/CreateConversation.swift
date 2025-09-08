import Fluent

struct CreateConversation: AsyncMigration {
    func prepare(on database: Database) async throws {
        try await database.schema("conversations")
            .id()
            .field("title", .string)
            .field("created_at", .datetime)
            .field("updated_at", .datetime)
            .create()
    }
    
    func revert(on database: Database) async throws {
        try await database.schema("conversations").delete()
    }
}
