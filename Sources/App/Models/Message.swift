import Fluent
import Vapor

final class Message: Model, Content {
    static let schema = "messages"
    
    @ID(key: .id)
    var id: UUID?
    
    @Parent(key: "sender_id")
    var sender: User
    
    @Parent(key: "conversation_id")
    var conversation: Conversation
    
    @Field(key: "content")
    var content: String
    
    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?
    
    init() { }
    
    init(id: UUID? = nil, senderID: UUID, conversationID: UUID, content: String) {
        self.id = id
        self.$sender.id = senderID
        self.$conversation.id = conversationID
        self.content = content
    }
}

extension Message {
    struct Create: Content {
        let content: String
    }
    
    struct Response: Content {
        let id: UUID?
        let sender: User.Public
        let conversationId: UUID
        let content: String
        let createdAt: Date?
    }
}
