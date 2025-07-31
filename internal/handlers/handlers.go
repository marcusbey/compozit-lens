package handlers

import (
	"compozit-spot/internal/services"
)

// Handlers holds all HTTP handlers
type Handlers struct {
	services *services.Services
}

// NewHandlers creates a new Handlers instance
func NewHandlers(services *services.Services) *Handlers {
	return &Handlers{
		services: services,
	}
}