import Fluent
import Vapor

final class ConversationParticipant: Model {
    static let schema = "conversation_participants"
    
    @ID(key: .id)
    var id: UUID?
    
    @Parent(key: "conversation_id")
    var conversation: Conversation
    
    @Parent(key: "user_id")
    var user: User
    
    @Timestamp(key: "joined_at", on: .create)
    var joinedAt: Date?
    
    init() { }
    
    init(id: UUID? = nil, conversationID: UUID, userID: UUID) {
        self.id = id
        self.$conversation.id = conversationID
        self.$user.id = userID
    }
}
