import Vapor
import Fluent
import JWT

struct AuthController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        let auth = routes.grouped("auth")
        auth.post("register", use: register)
        auth.post("login", use: login)
    }
    
    func register(req: Request) async throws -> Response {
        try User.Create.validate(content: req)
        let create = try req.content.decode(User.Create.self)
        
        // Check if user already exists
        let existingUser = try await User.query(on: req.db)
            .group(.or) { group in
                group.filter(\.$email == create.email)
                group.filter(\.$username == create.username)
            }
            .first()
        
        if existingUser != nil {
            throw Abort(.badRequest, reason: "A user with that email or username already exists")
        }
        
        // Create new user
        let passwordHash = try Bcrypt.hash(create.password)
        let user = User(
            email: create.email,
            username: create.username,
            passwordHash: passwordHash
        )
        
        try await user.save(on: req.db)
        
        let token = try user.generateToken(on: req.application)
        
        let response = AuthResponse(
            user: user.convertToPublic(),
            token: token
        )
        
        return try await response.encodeResponse(status: .created, for: req)
    }
    
    func login(req: Request) async throws -> AuthResponse {
        try User.Login.validate(content: req)
        let loginRequest = try req.content.decode(User.Login.self)
        
        guard let user = try await User.query(on: req.db)
            .filter(\.$email == loginRequest.email)
            .first()
        else {
            throw Abort(.unauthorized, reason: "Invalid email or password")
        }
        
        guard try user.verify(password: loginRequest.password) else {
            throw Abort(.unauthorized, reason: "Invalid email or password")
        }
        
        let token = try user.generateToken(on: req.application)
        
        return AuthResponse(
            user: user.convertToPublic(),
            token: token
        )
    }
}

struct AuthResponse: Content {
    let user: User.Public
    let token: String
}

extension User.Create: Validatable {
    static func validations(_ validations: inout Validations) {
        validations.add("email", as: String.self, is: .email)
        validations.add("username", as: String.self, is: .count(3...20))
        validations.add("password", as: String.self, is: .count(6...))
    }
}

extension User.Login: Validatable {
    static func validations(_ validations: inout Validations) {
        validations.add("email", as: String.self, is: .email)
        validations.add("password", as: String.self, is: !.empty)
    }
}
