package services

import (
	"compozit-spot/internal/agents"
)

// AgentService handles agent management
type AgentService struct {
	registry *agents.AgentRegistry
	bus      agents.AgentBus
}

// NewAgentService creates a new agent service
func NewAgentService(registry *agents.AgentRegistry, bus agents.AgentBus) *AgentService {
	return &AgentService{
		registry: registry,
		bus:      bus,
	}
}

// GetRegistry returns the agent registry
func (as *AgentService) GetRegistry() *agents.AgentRegistry {
	return as.registry
}

// GetBus returns the agent message bus
func (as *AgentService) GetBus() agents.AgentBus {
	return as.bus
}