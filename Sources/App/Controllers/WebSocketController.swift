import Vapor
import Fluent
import JWT

struct WebSocketController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        routes.webSocket("chat", ":conversationID") { req, ws in
            guard let conversationIdString = req.parameters.get("conversationID"),
                  let conversationId = UUID(uuidString: conversationIdString) else {
                _ = ws.close(code: .unsupportedData)
                return
            }
            
            // Get token from query parameter or header
            let token = req.query["token"] ?? req.headers.bearerAuthorization?.token
            
            guard let token = token else {
                _ = ws.close(code: .unsupportedData)
                return
            }
            
            do {
                let payload = try req.jwt.verify(token, as: UserPayload.self)
                guard let userID = UUID(uuidString: payload.subject.value) else {
                    _ = ws.close(code: .unsupportedData)
                    return
                }
                
                guard let user = try await User.find(userID, on: req.db) else {
                    _ = ws.close(code: .unsupportedData)
                    return
                }
                
                // Check if user is participant in conversation
                let isParticipant = try await ConversationParticipant.query(on: req.db)
                    .filter(\.$conversation.$id == conversationId)
                    .filter(\.$user.$id == userID)
                    .first() != nil
                
                guard isParticipant else {
                    _ = ws.close(code: .unsupportedData)
                    return
                }
                
                // Connect to WebSocket service
                if let webSocketService = req.application.webSocketService {
                    await webSocketService.connect(ws: ws, conversationId: conversationId, user: user)
                }
                
            } catch {
                _ = ws.close(code: .unsupportedData)
                return
            }
        }
    }
}
