import Vapor
import Fluent

struct ConversationController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        let conversations = routes.grouped("conversations")
        
        let protected = conversations.grouped(JWTMiddleware())
        protected.get(use: getAll)
        protected.post(use: create)
        protected.get(":conversationID", "messages", use: getMessages)
        protected.post(":conversationID", "messages", use: createMessage)
    }
    
    func getAll(req: Request) async throws -> [Conversation.Response] {
        let user = try req.auth.require(User.self)
        
        let conversations = try await user.$conversations.query(on: req.db)
            .with(\.$participants)
            .with(\.$messages) { messages in
                messages.with(\.$sender)
                    .sort(\.$createdAt, .descending)
                    .limit(1)
            }
            .all()
        
        return try conversations.map { conversation in
            let participants = conversation.participants.map { $0.convertToPublic() }
            let lastMessage = conversation.messages.first?.toResponse()
            
            return Conversation.Response(
                id: conversation.id,
                title: conversation.title,
                participants: participants,
                createdAt: conversation.createdAt,
                updatedAt: conversation.updatedAt,
                lastMessage: lastMessage
            )
        }
    }
    
    func create(req: Request) async throws -> Conversation.Response {
        let user = try req.auth.require(User.self)
        let createRequest = try req.content.decode(Conversation.Create.self)
        
        // Validate minimum participants
        if createRequest.participantIds.count < 1 {
            throw Abort(.badRequest, reason: "At least one other participant is required")
        }
        
        // Add current user to participants if not included
        var participantIds = Set(createRequest.participantIds)
        if let currentUserId = user.id {
            participantIds.insert(currentUserId)
        }
        
        // Validate all participants exist
        let participants = try await User.query(on: req.db)
            .filter(\.$id ~~ Array(participantIds))
            .all()
        
        if participants.count != participantIds.count {
            throw Abort(.badRequest, reason: "One or more participants not found")
        }
        
        // Create conversation
        let conversation = Conversation(title: createRequest.title)
        try await conversation.save(on: req.db)
        
        // Add participants
        for participantId in participantIds {
            let participant = ConversationParticipant(
                conversationID: conversation.id!,
                userID: participantId
            )
            try await participant.save(on: req.db)
        }
        
        // Return conversation with participants
        let participantsPublic = participants.map { $0.convertToPublic() }
        
        return Conversation.Response(
            id: conversation.id,
            title: conversation.title,
            participants: participantsPublic,
            createdAt: conversation.createdAt,
            updatedAt: conversation.updatedAt,
            lastMessage: nil
        )
    }
    
    func getMessages(req: Request) async throws -> [Message.Response] {
        let user = try req.auth.require(User.self)
        
        guard let conversationId = req.parameters.get("conversationID", as: UUID.self) else {
            throw Abort(.badRequest, reason: "Invalid conversation ID")
        }
        
        // Check if user is participant
        let isParticipant = try await ConversationParticipant.query(on: req.db)
            .filter(\.$conversation.$id == conversationId)
            .filter(\.$user.$id == user.id!)
            .first() != nil
        
        guard isParticipant else {
            throw Abort(.forbidden, reason: "Not a participant in this conversation")
        }
        
        // Get messages
        let messages = try await Message.query(on: req.db)
            .filter(\.$conversation.$id == conversationId)
            .with(\.$sender)
            .sort(\.$createdAt, .ascending)
            .all()
        
        return messages.compactMap { $0.toResponse() }
    }
    
    func createMessage(req: Request) async throws -> Message.Response {
        let user = try req.auth.require(User.self)
        let createRequest = try req.content.decode(Message.Create.self)
        
        guard let conversationId = req.parameters.get("conversationID", as: UUID.self) else {
            throw Abort(.badRequest, reason: "Invalid conversation ID")
        }
        
        // Check if user is participant
        let isParticipant = try await ConversationParticipant.query(on: req.db)
            .filter(\.$conversation.$id == conversationId)
            .filter(\.$user.$id == user.id!)
            .first() != nil
        
        guard isParticipant else {
            throw Abort(.forbidden, reason: "Not a participant in this conversation")
        }
        
        // Create message
        let message = Message(
            senderID: user.id!,
            conversationID: conversationId,
            content: createRequest.content
        )
        
        try await message.save(on: req.db)
        
        // Load sender for response
        try await message.$sender.load(on: req.db)
        
        // Notify WebSocket connections
        let messageResponse = message.toResponse()!
        if let webSocketService = req.application.webSocketService {
            await webSocketService.broadcast(message: messageResponse, to: conversationId)
        }
        
        return messageResponse
    }
}

extension Message {
    func toResponse() -> Message.Response? {
        guard let id = self.id,
              let conversationId = self.$conversation.id,
              let createdAt = self.createdAt else {
            return nil
        }
        
        return Message.Response(
            id: id,
            sender: self.sender.convertToPublic(),
            conversationId: conversationId,
            content: self.content,
            createdAt: createdAt
        )
    }
}
