package models

import (
	"time"

	"github.com/google/uuid"
)

// Property represents a real estate property
type Property struct {
	ID                  uuid.UUID  `json:"id" db:"id"`
	Source              string     `json:"source" db:"source"`
	ExternalID          string     `json:"external_id" db:"external_id"`
	Type                string     `json:"type" db:"type"`
	Status              string     `json:"status" db:"status"`
	Address             string     `json:"address" db:"address"`
	City                string     `json:"city" db:"city"`
	Province            string     `json:"province" db:"province"`
	PostalCode          string     `json:"postal_code" db:"postal_code"`
	Latitude            float64    `json:"latitude" db:"latitude"`
	Longitude           float64    `json:"longitude" db:"longitude"`
	Price               *float64   `json:"price" db:"price"`
	PriceLabel          string     `json:"price_label" db:"price_label"`
	Size                *float64   `json:"size" db:"size"`
	SizeUnit            string     `json:"size_unit" db:"size_unit"`
	Zoning              string     `json:"zoning" db:"zoning"`
	Description         string     `json:"description" db:"description"`
	DescriptionFR       string     `json:"description_fr" db:"description_fr"`
	Features            []string   `json:"features" db:"features"`
	Images              []string   `json:"images" db:"images"`
	Embedding           []float32  `json:"embedding,omitempty" db:"embedding"`
	EmbeddingFR         []float32  `json:"embedding_fr,omitempty" db:"embedding_fr"`
	SustainabilityScore *float64   `json:"sustainability_score" db:"sustainability_score"`
	ListingDate         time.Time  `json:"listing_date" db:"listing_date"`
	LastUpdated         time.Time  `json:"last_updated" db:"last_updated"`
	CreatedAt           time.Time  `json:"created_at" db:"created_at"`
	UpdatedAt           time.Time  `json:"updated_at" db:"updated_at"`
}

// PropertySearch represents search criteria for properties
type PropertySearch struct {
	Query          string             `json:"query"`
	Bounds         *GeoBounds         `json:"bounds"`
	PriceRange     *PriceRange        `json:"price_range"`
	SizeRange      *SizeRange         `json:"size_range"`
	PropertyTypes  []string           `json:"property_types"`
	Status         []string           `json:"status"`
	Features       []string           `json:"features"`
	ExcludeRisks   []string           `json:"exclude_risks"`
	Language       string             `json:"language"`
	Limit          int                `json:"limit"`
	Offset         int                `json:"offset"`
}

// GeoBounds represents geographic boundaries
type GeoBounds struct {
	North float64 `json:"north"`
	South float64 `json:"south"`
	East  float64 `json:"east"`
	West  float64 `json:"west"`
}

// PriceRange represents a price filter range
type PriceRange struct {
	Min *float64 `json:"min"`
	Max *float64 `json:"max"`
}

// SizeRange represents a size filter range
type SizeRange struct {
	Min *float64 `json:"min"`
	Max *float64 `json:"max"`
}

// User represents a user in the system
type User struct {
	ID               uuid.UUID  `json:"id" db:"id"`
	Email            string     `json:"email" db:"email"`
	HashedPassword   string     `json:"-" db:"hashed_password"`
	FirstName        string     `json:"first_name" db:"first_name"`
	LastName         string     `json:"last_name" db:"last_name"`
	Language         string     `json:"language" db:"language"`
	Preferences      UserPrefs  `json:"preferences" db:"preferences"`
	EmailVerified    bool       `json:"email_verified" db:"email_verified"`
	CreatedAt        time.Time  `json:"created_at" db:"created_at"`
	UpdatedAt        time.Time  `json:"updated_at" db:"updated_at"`
}

// UserPrefs represents user preferences
type UserPrefs struct {
	Currency         string   `json:"currency"`
	Units            string   `json:"units"`
	MapStyle         string   `json:"map_style"`
	NotifyNewListings bool    `json:"notify_new_listings"`
	SavedSearches    []string `json:"saved_searches"`
}

// ChatSession represents a conversation session
type ChatSession struct {
	ID        uuid.UUID `json:"id" db:"id"`
	UserID    *uuid.UUID `json:"user_id" db:"user_id"`
	Title     string    `json:"title" db:"title"`
	Language  string    `json:"language" db:"language"`
	Context   ChatContext `json:"context" db:"context"`
	CreatedAt time.Time `json:"created_at" db:"created_at"`
	UpdatedAt time.Time `json:"updated_at" db:"updated_at"`
}

// ChatMessage represents a single message in a conversation
type ChatMessage struct {
	ID        uuid.UUID `json:"id" db:"id"`
	SessionID uuid.UUID `json:"session_id" db:"session_id"`
	Role      string    `json:"role" db:"role"` // "user" or "assistant"
	Content   string    `json:"content" db:"content"`
	Metadata  MessageMetadata `json:"metadata" db:"metadata"`
	CreatedAt time.Time `json:"created_at" db:"created_at"`
}

// ChatContext represents the context of a conversation
type ChatContext struct {
	SearchHistory []PropertySearch `json:"search_history"`
	Preferences   UserPrefs        `json:"preferences"`
	LastQuery     string           `json:"last_query"`
	PropertyIDs   []uuid.UUID      `json:"property_ids"`
}

// MessageMetadata represents additional data for a message
type MessageMetadata struct {
	PropertyIDs []uuid.UUID   `json:"property_ids,omitempty"`
	MapBounds   *GeoBounds    `json:"map_bounds,omitempty"`
	SearchCriteria *PropertySearch `json:"search_criteria,omitempty"`
	AgentUsed   string        `json:"agent_used,omitempty"`
}

// Environmental represents environmental data for a location
type Environmental struct {
	Latitude    float64    `json:"latitude" db:"latitude"`
	Longitude   float64    `json:"longitude" db:"longitude"`
	FloodRisk   string     `json:"flood_risk" db:"flood_risk"`
	FireRisk    string     `json:"fire_risk" db:"fire_risk"`
	AirQuality  *float64   `json:"air_quality" db:"air_quality"`
	NoiseLevel  *float64   `json:"noise_level" db:"noise_level"`
	SoilQuality string     `json:"soil_quality" db:"soil_quality"`
	CreatedAt   time.Time  `json:"created_at" db:"created_at"`
}

// APIResponse represents a standard API response
type APIResponse struct {
	Success bool        `json:"success"`
	Data    interface{} `json:"data,omitempty"`
	Error   *APIError   `json:"error,omitempty"`
	Meta    *Meta       `json:"meta,omitempty"`
}

// APIError represents an API error
type APIError struct {
	Code    string `json:"code"`
	Message string `json:"message"`
	Details string `json:"details,omitempty"`
}

// Meta represents metadata for API responses
type Meta struct {
	Total  int `json:"total,omitempty"`
	Count  int `json:"count,omitempty"`
	Limit  int `json:"limit,omitempty"`
	Offset int `json:"offset,omitempty"`
	Page   int `json:"page,omitempty"`
}

// GeoJSONFeature represents a GeoJSON feature
type GeoJSONFeature struct {
	Type       string                 `json:"type"`
	Geometry   map[string]interface{} `json:"geometry"`
	Properties map[string]interface{} `json:"properties"`
}