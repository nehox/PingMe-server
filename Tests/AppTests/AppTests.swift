import XCTVapor
@testable import App

final class AppTests: XCTestCase {
    var app: Application!
    
    override func setUp() async throws {
        app = Application(.testing)
        try await configure(app)
    }
    
    override func tearDown() async throws {
        app.shutdown()
    }
    
    func testHealthCheck() async throws {
        try await app.test(.GET, "/") { res in
            XCTAssertEqual(res.status, .ok)
            let response = try res.content.decode([String: String].self)
            XCTAssertEqual(response["status"], "ok")
        }
    }
    
    func testUserRegistration() async throws {
        let user = User.Create(
            email: "test@example.com",
            username: "testuser",
            password: "password123"
        )
        
        try await app.test(.POST, "/api/v1/auth/register", beforeRequest: { req in
            try req.content.encode(user)
        }) { res in
            XCTAssertEqual(res.status, .created)
            let authResponse = try res.content.decode(AuthResponse.self)
            XCTAssertEqual(authResponse.user.email, user.email)
            XCTAssertEqual(authResponse.user.username, user.username)
            XCTAssertFalse(authResponse.token.isEmpty)
        }
    }
    
    func testUserLogin() async throws {
        // First register a user
        let user = User.Create(
            email: "test@example.com",
            username: "testuser",
            password: "password123"
        )
        
        try await app.test(.POST, "/api/v1/auth/register", beforeRequest: { req in
            try req.content.encode(user)
        })
        
        // Then login
        let loginRequest = User.Login(
            email: user.email,
            password: user.password
        )
        
        try await app.test(.POST, "/api/v1/auth/login", beforeRequest: { req in
            try req.content.encode(loginRequest)
        }) { res in
            XCTAssertEqual(res.status, .ok)
            let authResponse = try res.content.decode(AuthResponse.self)
            XCTAssertEqual(authResponse.user.email, user.email)
            XCTAssertFalse(authResponse.token.isEmpty)
        }
    }
    
    func testGetCurrentUser() async throws {
        // Register and get token
        let user = User.Create(
            email: "test@example.com",
            username: "testuser",
            password: "password123"
        )
        
        var token: String = ""
        
        try await app.test(.POST, "/api/v1/auth/register", beforeRequest: { req in
            try req.content.encode(user)
        }) { res in
            let authResponse = try res.content.decode(AuthResponse.self)
            token = authResponse.token
        }
        
        // Test authenticated request
        try await app.test(.GET, "/api/v1/users/me", beforeRequest: { req in
            req.headers.bearerAuthorization = BearerAuthorization(token: token)
        }) { res in
            XCTAssertEqual(res.status, .ok)
            let userResponse = try res.content.decode(User.Public.self)
            XCTAssertEqual(userResponse.email, user.email)
            XCTAssertEqual(userResponse.username, user.username)
        }
    }
}
