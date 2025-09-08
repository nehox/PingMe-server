import Vapor
import Fluent
import JWT

struct UserController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        let users = routes.grouped("users")
        
        let protected = users.grouped(JWTMiddleware())
        protected.get("me", use: getMe)
        protected.get(use: getAll)
    }
    
    func getMe(req: Request) async throws -> User.Public {
        let user = try req.auth.require(User.self)
        return user.convertToPublic()
    }
    
    func getAll(req: Request) async throws -> [User.Public] {
        let users = try await User.query(on: req.db).all()
        return users.map { $0.convertToPublic() }
    }
}

struct JWTMiddleware: AsyncMiddleware {
    func respond(to request: Request, chaindTo next: AsyncResponder) async throws -> Response {
        guard let token = request.headers.bearerAuthorization?.token else {
            throw Abort(.unauthorized, reason: "Missing authorization header")
        }
        
        do {
            let payload = try request.jwt.verify(token, as: UserPayload.self)
            guard let userID = UUID(uuidString: payload.subject.value) else {
                throw Abort(.unauthorized, reason: "Invalid user ID in token")
            }
            
            guard let user = try await User.find(userID, on: request.db) else {
                throw Abort(.unauthorized, reason: "User not found")
            }
            
            request.auth.login(user)
            return try await next.respond(to: request)
        } catch {
            throw Abort(.unauthorized, reason: "Invalid token")
        }
    }
}
