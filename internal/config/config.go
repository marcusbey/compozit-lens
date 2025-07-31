package config

import (
	"os"
	"strconv"
)

// Config holds all configuration for the application
type Config struct {
	Environment      string
	Port             string
	DatabaseURL      string
	RedisURL         string
	AnthropicAPIKey  string
	MapboxToken      string
	JWTSecret        string
	LogLevel         string
	MaxConnections   int
	EnableTLS        bool
}

// Load returns a new Config struct populated from environment variables
func Load() *Config {
	maxConn, _ := strconv.Atoi(getEnv("MAX_DB_CONNECTIONS", "10"))
	enableTLS, _ := strconv.ParseBool(getEnv("ENABLE_TLS", "false"))

	return &Config{
		Environment:      getEnv("ENVIRONMENT", "development"),
		Port:             getEnv("PORT", "8080"),
		DatabaseURL:      getEnv("DATABASE_URL", "postgres://user:password@localhost:5432/compozit_spot_dev?sslmode=disable"),
		RedisURL:         getEnv("REDIS_URL", "redis://localhost:6379"),
		AnthropicAPIKey:  getEnv("ANTHROPIC_API_KEY", ""),
		MapboxToken:      getEnv("MAPBOX_ACCESS_TOKEN", ""),
		JWTSecret:        getEnv("JWT_SECRET", "development-secret-key"),
		LogLevel:         getEnv("LOG_LEVEL", "info"),
		MaxConnections:   maxConn,
		EnableTLS:        enableTLS,
	}
}

// getEnv gets an environment variable with a default value
func getEnv(key, defaultValue string) string {
	if value := os.Getenv(key); value != "" {
		return value
	}
	return defaultValue
}