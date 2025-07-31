package services

import (
	"context"
	"database/sql"
	"fmt"

	"compozit-spot/internal/agents"
	"compozit-spot/internal/models"
	"compozit-spot/pkg/claude"

	"github.com/google/uuid"
	"github.com/redis/go-redis/v9"
)

// ChatService handles chat-related business logic
type ChatService struct {
	db            *sql.DB
	redis         *redis.Client
	claudeClient  *claude.Client
	agentRegistry *agents.AgentRegistry
}

// NewChatService creates a new chat service
func NewChatService(db *sql.DB, redis *redis.Client, claudeClient *claude.Client, agentRegistry *agents.AgentRegistry) *ChatService {
	return &ChatService{
		db:            db,
		redis:         redis,
		claudeClient:  claudeClient,
		agentRegistry: agentRegistry,
	}
}

// ProcessMessage processes a chat message and returns a response
func (cs *ChatService) ProcessMessage(sessionID uuid.UUID, message string, language string) (*models.ChatMessage, error) {
	ctx := context.Background()

	// Create agent context
	agentContext := &agents.AgentContext{
		SessionID: sessionID,
		Language:  language,
	}

	// Get search agents
	searchAgents := cs.agentRegistry.GetByType(agents.SearchAgentType)
	if len(searchAgents) == 0 {
		return nil, fmt.Errorf("no search agents available")
	}

	// Send message to search agent
	searchAgent := searchAgents[0]
	agentMessage := agents.CreateAgentMessage(
		searchAgent.GetID(),
		"parse_query",
		map[string]interface{}{
			"query": message,
		},
		agentContext,
	)

	response, err := searchAgent.Process(ctx, agentMessage)
	if err != nil {
		return nil, fmt.Errorf("failed to process message with search agent: %w", err)
	}

	// Create chat message response
	chatMessage := &models.ChatMessage{
		ID:        uuid.New(),
		SessionID: sessionID,
		Role:      "assistant",
		Content:   cs.formatAgentResponse(response),
		Metadata: models.MessageMetadata{
			AgentUsed: searchAgent.GetID(),
		},
	}

	return chatMessage, nil
}

// formatAgentResponse formats an agent response for display
func (cs *ChatService) formatAgentResponse(response *agents.AgentResponse) string {
	if !response.Success {
		return fmt.Sprintf("I encountered an error: %s", response.Error)
	}

	// Extract search criteria if available
	if criteria, ok := response.Data["search_criteria"]; ok {
		return fmt.Sprintf("I understand you're looking for properties. Let me search based on your criteria: %v", criteria)
	}

	return "I've processed your request and will search for matching properties."
}

// CreateSession creates a new chat session
func (cs *ChatService) CreateSession(userID *uuid.UUID, language string) (*models.ChatSession, error) {
	session := &models.ChatSession{
		ID:       uuid.New(),
		UserID:   userID,
		Title:    "New Property Search",
		Language: language,
		Context: models.ChatContext{
			SearchHistory: []models.PropertySearch{},
			Preferences:   models.UserPrefs{},
		},
	}

	// In a real implementation, this would be saved to the database
	return session, nil
}