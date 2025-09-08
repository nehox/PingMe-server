import Vapor
import VaporSwagger

func routes(_ app: Application) throws {
    // Health check
    app.get { req async in
        return [
            "status": "ok",
            "message": "PingMe Server is running",
            "version": "1.0.0"
        ]
    }
    
    // API routes
    let api = app.grouped("api", "v1")
    
    // Register controllers
    try api.register(collection: AuthController())
    try api.register(collection: UserController())
    try api.register(collection: ConversationController())
    try api.register(collection: WebSocketController())
    
    // Swagger documentation (in development only)
    if app.environment == .development {
        try app.register(collection: SwaggerController())
    }
}

struct SwaggerController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        routes.get("docs") { req in
            return req.redirect(to: "/docs/")
        }
        
        routes.get("docs", "**") { req -> Response in
            let path = req.url.path.replacingOccurrences(of: "/docs/", with: "")
            
            if path.isEmpty || path == "/" {
                return Response(
                    status: .ok,
                    headers: HTTPHeaders([("Content-Type", "text/html")]),
                    body: .init(string: swaggerHTML)
                )
            }
            
            throw Abort(.notFound)
        }
        
        routes.get("openapi.json") { req in
            return openAPISpec
        }
    }
}

private let swaggerHTML = """
<!DOCTYPE html>
<html>
<head>
    <title>PingMe API Documentation</title>
    <link rel="stylesheet" type="text/css" href="https://unpkg.com/swagger-ui-dist@3.52.5/swagger-ui.css" />
    <style>
        html { box-sizing: border-box; overflow: -moz-scrollbars-vertical; overflow-y: scroll; }
        *, *:before, *:after { box-sizing: inherit; }
        body { margin:0; background: #fafafa; }
    </style>
</head>
<body>
    <div id="swagger-ui"></div>
    <script src="https://unpkg.com/swagger-ui-dist@3.52.5/swagger-ui-bundle.js"></script>
    <script src="https://unpkg.com/swagger-ui-dist@3.52.5/swagger-ui-standalone-preset.js"></script>
    <script>
        window.onload = function() {
            const ui = SwaggerUIBundle({
                url: '/openapi.json',
                dom_id: '#swagger-ui',
                deepLinking: true,
                presets: [
                    SwaggerUIBundle.presets.apis,
                    SwaggerUIStandalonePreset
                ],
                plugins: [
                    SwaggerUIBundle.plugins.DownloadUrl
                ],
                layout: "StandaloneLayout"
            });
        };
    </script>
</body>
</html>
"""

private let openAPISpec: [String: Any] = [
    "openapi": "3.0.0",
    "info": [
        "title": "PingMe API",
        "description": "Real-time chat application API",
        "version": "1.0.0"
    ],
    "servers": [
        ["url": "http://localhost:8080/api/v1", "description": "Development server"]
    ],
    "components": [
        "securitySchemes": [
            "bearerAuth": [
                "type": "http",
                "scheme": "bearer",
                "bearerFormat": "JWT"
            ]
        ]
    ],
    "paths": [
        "/auth/register": [
            "post": [
                "summary": "Register a new user",
                "requestBody": [
                    "required": true,
                    "content": [
                        "application/json": [
                            "schema": [
                                "type": "object",
                                "properties": [
                                    "email": ["type": "string", "format": "email"],
                                    "username": ["type": "string"],
                                    "password": ["type": "string", "minLength": 6]
                                ],
                                "required": ["email", "username", "password"]
                            ]
                        ]
                    ]
                ],
                "responses": [
                    "201": ["description": "User created successfully"],
                    "400": ["description": "Invalid input or user exists"]
                ]
            ]
        ],
        "/auth/login": [
            "post": [
                "summary": "Login user",
                "requestBody": [
                    "required": true,
                    "content": [
                        "application/json": [
                            "schema": [
                                "type": "object",
                                "properties": [
                                    "email": ["type": "string", "format": "email"],
                                    "password": ["type": "string"]
                                ],
                                "required": ["email", "password"]
                            ]
                        ]
                    ]
                ],
                "responses": [
                    "200": ["description": "Login successful"],
                    "401": ["description": "Invalid credentials"]
                ]
            ]
        ],
        "/users/me": [
            "get": [
                "summary": "Get current user profile",
                "security": [["bearerAuth": []]],
                "responses": [
                    "200": ["description": "User profile"],
                    "401": ["description": "Unauthorized"]
                ]
            ]
        ],
        "/users": [
            "get": [
                "summary": "Get all users",
                "security": [["bearerAuth": []]],
                "responses": [
                    "200": ["description": "List of users"],
                    "401": ["description": "Unauthorized"]
                ]
            ]
        ],
        "/conversations": [
            "get": [
                "summary": "Get user conversations",
                "security": [["bearerAuth": []]],
                "responses": [
                    "200": ["description": "List of conversations"],
                    "401": ["description": "Unauthorized"]
                ]
            ],
            "post": [
                "summary": "Create new conversation",
                "security": [["bearerAuth": []]],
                "requestBody": [
                    "required": true,
                    "content": [
                        "application/json": [
                            "schema": [
                                "type": "object",
                                "properties": [
                                    "participantIds": [
                                        "type": "array",
                                        "items": ["type": "string", "format": "uuid"]
                                    ],
                                    "title": ["type": "string"]
                                ],
                                "required": ["participantIds"]
                            ]
                        ]
                    ]
                ],
                "responses": [
                    "201": ["description": "Conversation created"],
                    "400": ["description": "Invalid input"],
                    "401": ["description": "Unauthorized"]
                ]
            ]
        ],
        "/conversations/{conversationId}/messages": [
            "get": [
                "summary": "Get conversation messages",
                "security": [["bearerAuth": []]],
                "parameters": [
                    [
                        "name": "conversationId",
                        "in": "path",
                        "required": true,
                        "schema": ["type": "string", "format": "uuid"]
                    ]
                ],
                "responses": [
                    "200": ["description": "List of messages"],
                    "401": ["description": "Unauthorized"],
                    "403": ["description": "Forbidden"]
                ]
            ],
            "post": [
                "summary": "Send message to conversation",
                "security": [["bearerAuth": []]],
                "parameters": [
                    [
                        "name": "conversationId",
                        "in": "path",
                        "required": true,
                        "schema": ["type": "string", "format": "uuid"]
                    ]
                ],
                "requestBody": [
                    "required": true,
                    "content": [
                        "application/json": [
                            "schema": [
                                "type": "object",
                                "properties": [
                                    "content": ["type": "string"]
                                ],
                                "required": ["content"]
                            ]
                        ]
                    ]
                ],
                "responses": [
                    "201": ["description": "Message sent"],
                    "400": ["description": "Invalid input"],
                    "401": ["description": "Unauthorized"],
                    "403": ["description": "Forbidden"]
                ]
            ]
        ]
    ]
]
