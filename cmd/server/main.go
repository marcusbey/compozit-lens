package main

import (
	"log"
	"os"

	"compozit-spot/internal/config"
	"compozit-spot/internal/database"
	"compozit-spot/internal/handlers"
	"compozit-spot/internal/services"
	"compozit-spot/pkg/claude"

	"github.com/gin-gonic/gin"
	"github.com/joho/godotenv"
)

func main() {
	// Load environment variables
	if err := godotenv.Load(); err != nil {
		log.Println("No .env file found, using system environment variables")
	}

	// Load configuration
	cfg := config.Load()

	// Initialize database
	db, err := database.Connect(cfg.DatabaseURL)
	if err != nil {
		log.Fatalf("Failed to connect to database: %v", err)
	}
	defer db.Close()

	// Initialize Redis
	redis := database.ConnectRedis(cfg.RedisURL)
	defer redis.Close()

	// Initialize Claude client
	claudeClient := claude.NewClient(cfg.AnthropicAPIKey)

	// Initialize services
	services := services.NewServices(db, redis, claudeClient)

	// Initialize handlers
	handlers := handlers.NewHandlers(services)

	// Setup Gin router
	if cfg.Environment == "production" {
		gin.SetMode(gin.ReleaseMode)
	}

	router := gin.Default()

	// Setup middleware
	router.Use(gin.Logger())
	router.Use(gin.Recovery())
	router.Use(corsMiddleware())

	// Setup routes
	setupRoutes(router, handlers)

	// Start server
	port := cfg.Port
	if port == "" {
		port = "8080"
	}

	log.Printf("Server starting on port %s", port)
	if err := router.Run(":" + port); err != nil {
		log.Fatalf("Failed to start server: %v", err)
	}
}

func corsMiddleware() gin.HandlerFunc {
	return func(c *gin.Context) {
		c.Header("Access-Control-Allow-Origin", "*")
		c.Header("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
		c.Header("Access-Control-Allow-Headers", "Origin, Content-Type, Accept, Authorization")

		if c.Request.Method == "OPTIONS" {
			c.AbortWithStatus(204)
			return
		}

		c.Next()
	}
}

func setupRoutes(router *gin.Engine, h *handlers.Handlers) {
	// Health check
	router.GET("/health", h.HealthCheck)

	// API routes
	api := router.Group("/api/v1")
	{
		// Chat endpoints
		api.POST("/chat", h.ProcessChat)
		api.GET("/ws", h.WebSocketHandler)

		// Property endpoints
		api.POST("/properties/search", h.SearchProperties)
		api.GET("/properties/:id", h.GetProperty)
		api.POST("/properties/viewport", h.GetPropertiesInViewport)
		api.POST("/properties/search/nearby", h.GetPropertiesNearPoint)

		// Map endpoints
		api.GET("/map/tiles/:z/:x/:y", h.GetMapTiles)
		api.GET("/environmental/:lat/:lng", h.GetEnvironmentalData)
	}

	// Serve static files
	router.Static("/assets", "./assets")
}