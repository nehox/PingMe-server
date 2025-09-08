import Vapor
import Fluent
import FluentPostgresDriver
import JWT

// Configure your application
public func configure(_ app: Application) async throws {
    // Configure database
    try configureDatabase(app)
    
    // Configure JWT
    try configureJWT(app)
    
    // Configure middleware
    try configureMiddleware(app)
    
    // Configure migrations
    try configureMigrations(app)
    
    // Configure routes
    try configureRoutes(app)
    
    // Configure WebSocket service
    configureWebSocketService(app)
}

private func configureDatabase(_ app: Application) throws {
    app.databases.use(.postgres(
        hostname: Environment.get("DATABASE_HOST") ?? "localhost",
        port: Environment.get("DATABASE_PORT").flatMap(Int.init(_:)) ?? 5432,
        username: Environment.get("DATABASE_USERNAME") ?? "postgres",
        password: Environment.get("DATABASE_PASSWORD") ?? "password",
        database: Environment.get("DATABASE_NAME") ?? "pingme"
    ), as: .psql)
}

private func configureJWT(_ app: Application) throws {
    let jwtSecret = Environment.get("JWT_SECRET") ?? "secret-key"
    app.jwt.signers.use(.hs256(key: jwtSecret))
}

private func configureMiddleware(_ app: Application) throws {
    // Configure CORS
    let corsConfiguration = CORSMiddleware.Configuration(
        allowedOrigin: .all,
        allowedMethods: [.GET, .POST, .PUT, .DELETE, .OPTIONS],
        allowedHeaders: [.accept, .authorization, .contentType, .origin, .xRequestedWith, .userAgent, .accessControlAllowOrigin]
    )
    app.middleware.use(CORSMiddleware(configuration: corsConfiguration), at: .beginning)
    
    // Configure Error Middleware
    app.middleware.use(ErrorMiddleware.default(environment: app.environment))
}

private func configureMigrations(_ app: Application) throws {
    app.migrations.add(CreateUser())
    app.migrations.add(CreateConversation())
    app.migrations.add(CreateMessage())
    app.migrations.add(CreateConversationParticipant())
}

private func configureRoutes(_ app: Application) throws {
    try routes(app)
}

private func configureWebSocketService(_ app: Application) {
    app.webSocketService = WebSocketService()
}
