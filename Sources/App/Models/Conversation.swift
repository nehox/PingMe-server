import Fluent
import Vapor

final class Conversation: Model, Content {
    static let schema = "conversations"
    
    @ID(key: .id)
    var id: UUID?
    
    @Field(key: "title")
    var title: String?
    
    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?
    
    @Timestamp(key: "updated_at", on: .update)
    var updatedAt: Date?
    
    // Relationships
    @Siblings(through: ConversationParticipant.self, from: \.$conversation, to: \.$user)
    var participants: [User]
    
    @Children(for: \.$conversation)
    var messages: [Message]
    
    init() { }
    
    init(id: UUID? = nil, title: String? = nil) {
        self.id = id
        self.title = title
    }
}

extension Conversation {
    struct Create: Content {
        let participantIds: [UUID]
        let title: String?
    }
    
    struct Response: Content {
        let id: UUID?
        let title: String?
        let participants: [User.Public]
        let createdAt: Date?
        let updatedAt: Date?
        let lastMessage: Message.Response?
    }
}
