package agents

import (
	"context"
	"encoding/json"
	"fmt"
	"time"

	"compozit-spot/internal/models"
	"compozit-spot/pkg/claude"

	"github.com/google/uuid"
)

// AgentType represents different types of agents
type AgentType string

const (
	SearchAgentType   AgentType = "search"
	PropertyAgentType AgentType = "property"
	MapAgentType      AgentType = "map"
	InsightAgentType  AgentType = "insight"
)

// Agent interface defines the common functionality for all agents
type Agent interface {
	GetID() string
	GetType() AgentType
	Process(ctx context.Context, message *AgentMessage) (*AgentResponse, error)
	Initialize() error
	Shutdown() error
}

// AgentMessage represents a message sent to an agent
type AgentMessage struct {
	ID        string                 `json:"id"`
	Type      string                 `json:"type"`
	AgentID   string                 `json:"agent_id"`
	RequestID string                 `json:"request_id"`
	Payload   map[string]interface{} `json:"payload"`
	Language  string                 `json:"language"`
	Context   *AgentContext          `json:"context"`
	Timestamp time.Time              `json:"timestamp"`
}

// AgentResponse represents a response from an agent
type AgentResponse struct {
	ID        string                 `json:"id"`
	AgentID   string                 `json:"agent_id"`
	RequestID string                 `json:"request_id"`
	Success   bool                   `json:"success"`
	Data      map[string]interface{} `json:"data"`
	Error     string                 `json:"error,omitempty"`
	Actions   []AgentAction          `json:"actions,omitempty"`
	Timestamp time.Time              `json:"timestamp"`
}

// AgentContext represents the context shared between agents
type AgentContext struct {
	UserID          *uuid.UUID              `json:"user_id"`
	SessionID       uuid.UUID               `json:"session_id"`
	Language        string                  `json:"language"`
	SearchHistory   []models.PropertySearch `json:"search_history"`
	PropertyIDs     []uuid.UUID             `json:"property_ids"`
	MapBounds       *models.GeoBounds       `json:"map_bounds"`
	ConversationHistory []models.ChatMessage `json:"conversation_history"`
}

// AgentAction represents an action that should be taken as a result of agent processing
type AgentAction struct {
	Type    string                 `json:"type"`
	Target  string                 `json:"target"`
	Payload map[string]interface{} `json:"payload"`
}

// BaseAgent provides common functionality for all agents
type BaseAgent struct {
	id          string
	agentType   AgentType
	claudeClient *claude.Client
	bus         AgentBus
}

// NewBaseAgent creates a new base agent
func NewBaseAgent(agentType AgentType, claudeClient *claude.Client, bus AgentBus) *BaseAgent {
	return &BaseAgent{
		id:          fmt.Sprintf("%s-%s", agentType, uuid.New().String()[:8]),
		agentType:   agentType,
		claudeClient: claudeClient,
		bus:         bus,
	}
}

// GetID returns the agent's unique identifier
func (a *BaseAgent) GetID() string {
	return a.id
}

// GetType returns the agent's type
func (a *BaseAgent) GetType() AgentType {
	return a.agentType
}

// SendMessage sends a message using Claude API
func (a *BaseAgent) SendMessage(ctx context.Context, systemPrompt string, userMessage string, language string) (*claude.ChatResponse, error) {
	messages := []claude.Message{
		{
			Role:    "user",
			Content: userMessage,
		},
	}

	// Add language-specific instructions
	if language == "fr" {
		systemPrompt += "\n\nPlease respond in French (français)."
	} else {
		systemPrompt += "\n\nPlease respond in English."
	}

	req := &claude.ChatRequest{
		Model:       claude.ModelClaude,
		MaxTokens:   4096,
		Messages:    messages,
		System:      systemPrompt,
		Temperature: 0.7,
	}

	return a.claudeClient.Chat(req)
}

// SendStreamingMessage sends a streaming message using Claude API
func (a *BaseAgent) SendStreamingMessage(ctx context.Context, systemPrompt string, userMessage string, language string) (<-chan claude.StreamEvent, <-chan error) {
	messages := []claude.Message{
		{
			Role:    "user",
			Content: userMessage,
		},
	}

	// Add language-specific instructions
	if language == "fr" {
		systemPrompt += "\n\nPlease respond in French (français)."
	} else {
		systemPrompt += "\n\nPlease respond in English."
	}

	req := &claude.ChatRequest{
		Model:       claude.ModelClaude,
		MaxTokens:   4096,
		Messages:    messages,
		System:      systemPrompt,
		Temperature: 0.7,
	}

	return a.claudeClient.ChatStream(req)
}

// AgentBus defines the interface for agent communication
type AgentBus interface {
	Register(agent Agent) error
	Unregister(agentID string) error
	Send(message *AgentMessage) (*AgentResponse, error)
	SendAsync(message *AgentMessage) error
	Broadcast(message *AgentMessage) error
	Subscribe(agentID string, messageType string) (<-chan *AgentMessage, error)
	Unsubscribe(agentID string, messageType string) error
}

// AgentRegistry manages all registered agents
type AgentRegistry struct {
	agents map[string]Agent
	bus    AgentBus
}

// NewAgentRegistry creates a new agent registry
func NewAgentRegistry(bus AgentBus) *AgentRegistry {
	return &AgentRegistry{
		agents: make(map[string]Agent),
		bus:    bus,
	}
}

// Register registers a new agent
func (r *AgentRegistry) Register(agent Agent) error {
	r.agents[agent.GetID()] = agent
	return r.bus.Register(agent)
}

// Get retrieves an agent by ID
func (r *AgentRegistry) Get(agentID string) (Agent, bool) {
	agent, exists := r.agents[agentID]
	return agent, exists
}

// GetByType retrieves agents by type
func (r *AgentRegistry) GetByType(agentType AgentType) []Agent {
	var agents []Agent
	for _, agent := range r.agents {
		if agent.GetType() == agentType {
			agents = append(agents, agent)
		}
	}
	return agents
}

// List returns all registered agents
func (r *AgentRegistry) List() []Agent {
	agents := make([]Agent, 0, len(r.agents))
	for _, agent := range r.agents {
		agents = append(agents, agent)
	}
	return agents
}

// Shutdown shuts down all agents
func (r *AgentRegistry) Shutdown() error {
	for _, agent := range r.agents {
		if err := agent.Shutdown(); err != nil {
			return fmt.Errorf("failed to shutdown agent %s: %w", agent.GetID(), err)
		}
	}
	return nil
}

// MessageBus implements the AgentBus interface
type MessageBus struct {
	agents      map[string]Agent
	subscribers map[string]map[string]chan *AgentMessage
}

// NewMessageBus creates a new message bus
func NewMessageBus() *MessageBus {
	return &MessageBus{
		agents:      make(map[string]Agent),
		subscribers: make(map[string]map[string]chan *AgentMessage),
	}
}

// Register registers an agent with the message bus
func (mb *MessageBus) Register(agent Agent) error {
	mb.agents[agent.GetID()] = agent
	if err := agent.Initialize(); err != nil {
		return fmt.Errorf("failed to initialize agent %s: %w", agent.GetID(), err)
	}
	return nil
}

// Unregister unregisters an agent from the message bus
func (mb *MessageBus) Unregister(agentID string) error {
	if agent, exists := mb.agents[agentID]; exists {
		if err := agent.Shutdown(); err != nil {
			return fmt.Errorf("failed to shutdown agent %s: %w", agentID, err)
		}
		delete(mb.agents, agentID)
	}
	return nil
}

// Send sends a message to a specific agent
func (mb *MessageBus) Send(message *AgentMessage) (*AgentResponse, error) {
	agent, exists := mb.agents[message.AgentID]
	if !exists {
		return nil, fmt.Errorf("agent %s not found", message.AgentID)
	}

	ctx := context.Background()
	return agent.Process(ctx, message)
}

// SendAsync sends a message asynchronously
func (mb *MessageBus) SendAsync(message *AgentMessage) error {
	go func() {
		_, err := mb.Send(message)
		if err != nil {
			// Log error or handle it appropriately
			fmt.Printf("Error processing async message: %v\n", err)
		}
	}()
	return nil
}

// Broadcast sends a message to all agents
func (mb *MessageBus) Broadcast(message *AgentMessage) error {
	for _, agent := range mb.agents {
		go func(a Agent) {
			ctx := context.Background()
			_, err := a.Process(ctx, message)
			if err != nil {
				fmt.Printf("Error broadcasting to agent %s: %v\n", a.GetID(), err)
			}
		}(agent)
	}
	return nil
}

// Subscribe allows an agent to subscribe to specific message types
func (mb *MessageBus) Subscribe(agentID string, messageType string) (<-chan *AgentMessage, error) {
	if mb.subscribers[agentID] == nil {
		mb.subscribers[agentID] = make(map[string]chan *AgentMessage)
	}
	
	ch := make(chan *AgentMessage, 100)
	mb.subscribers[agentID][messageType] = ch
	return ch, nil
}

// Unsubscribe removes a subscription
func (mb *MessageBus) Unsubscribe(agentID string, messageType string) error {
	if subs, exists := mb.subscribers[agentID]; exists {
		if ch, exists := subs[messageType]; exists {
			close(ch)
			delete(subs, messageType)
		}
	}
	return nil
}

// CreateAgentMessage creates a new agent message
func CreateAgentMessage(agentID, messageType string, payload map[string]interface{}, context *AgentContext) *AgentMessage {
	return &AgentMessage{
		ID:        uuid.New().String(),
		Type:      messageType,
		AgentID:   agentID,
		RequestID: uuid.New().String(),
		Payload:   payload,
		Language:  context.Language,
		Context:   context,
		Timestamp: time.Now(),
	}
}