import Vapor
import NIOCore

class WebSocketService: Sendable {
    private let connections = ConnectionManager()
    
    func connect(ws: WebSocket, conversationId: UUID, user: User) async {
        await connections.add(ws: ws, conversationId: conversationId, userId: user.id!)
        
        ws.onClose.whenComplete { _ in
            Task {
                await self.connections.remove(ws: ws, conversationId: conversationId, userId: user.id!)
            }
        }
    }
    
    func broadcast(message: Message.Response, to conversationId: UUID) async {
        await connections.broadcast(message: message, to: conversationId)
    }
}

private actor ConnectionManager {
    private var connections: [UUID: [UUID: WebSocket]] = [:]
    
    func add(ws: WebSocket, conversationId: UUID, userId: UUID) {
        if connections[conversationId] == nil {
            connections[conversationId] = [:]
        }
        connections[conversationId]?[userId] = ws
    }
    
    func remove(ws: WebSocket, conversationId: UUID, userId: UUID) {
        connections[conversationId]?[userId] = nil
        if connections[conversationId]?.isEmpty == true {
            connections[conversationId] = nil
        }
    }
    
    func broadcast(message: Message.Response, to conversationId: UUID) {
        guard let conversationConnections = connections[conversationId] else { return }
        
        for (_, ws) in conversationConnections {
            do {
                let data = try JSONEncoder().encode(message)
                ws.send(data)
            } catch {
                print("Failed to encode message: \(error)")
            }
        }
    }
}

extension Application {
    private struct WebSocketServiceKey: StorageKey {
        typealias Value = WebSocketService
    }
    
    var webSocketService: WebSocketService? {
        get {
            self.storage[WebSocketServiceKey.self]
        }
        set {
            self.storage[WebSocketServiceKey.self] = newValue
        }
    }
}
