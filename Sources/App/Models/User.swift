import Fluent
import Vapor
import JWT

final class User: Model, Content {
    static let schema = "users"
    
    @ID(key: .id)
    var id: UUID?
    
    @Field(key: "email")
    var email: String
    
    @Field(key: "username")
    var username: String
    
    @Field(key: "password_hash")
    var passwordHash: String
    
    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?
    
    @Timestamp(key: "updated_at", on: .update)
    var updatedAt: Date?
    
    // Relationships
    @Siblings(through: ConversationParticipant.self, from: \.$user, to: \.$conversation)
    var conversations: [Conversation]
    
    @Children(for: \.$sender)
    var messages: [Message]
    
    init() { }
    
    init(id: UUID? = nil, email: String, username: String, passwordHash: String) {
        self.id = id
        self.email = email
        self.username = username
        self.passwordHash = passwordHash
    }
    
    func generateToken(on app: Application) throws -> String {
        let payload = UserPayload(
            subject: SubjectClaim(value: self.id?.uuidString ?? ""),
            expiration: ExpirationClaim(value: Date().addingTimeInterval(86400)) // 24 hours
        )
        return try app.jwt.signers.sign(payload)
    }
}

struct UserPayload: JWTPayload {
    var subject: SubjectClaim
    var expiration: ExpirationClaim
    
    func verify(using signer: JWTSigner) throws {
        try self.expiration.verifyNotExpired()
    }
}

extension User {
    struct Create: Content {
        let email: String
        let username: String
        let password: String
    }
    
    struct Login: Content {
        let email: String
        let password: String
    }
    
    struct Public: Content {
        let id: UUID?
        let email: String
        let username: String
        let createdAt: Date?
    }
    
    func convertToPublic() -> Public {
        return Public(id: id, email: email, username: username, createdAt: createdAt)
    }
}

extension User: ModelAuthenticatable {
    static let usernameKey = \User.$email
    static let passwordHashKey = \User.$passwordHash
    
    func verify(password: String) throws -> Bool {
        try Bcrypt.verify(password, created: self.passwordHash)
    }
}

extension User: Authenticatable { }
