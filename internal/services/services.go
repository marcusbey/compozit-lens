package services

import (
	"database/sql"

	"compozit-spot/internal/agents"
	"compozit-spot/pkg/claude"

	"github.com/redis/go-redis/v9"
)

// Services holds all service dependencies
type Services struct {
	Property   *PropertyService
	Chat       *ChatService
	Map        *MapService
	Agent      *AgentService
	User       *UserService
}

// NewServices creates a new Services instance
func NewServices(db *sql.DB, redis *redis.Client, claudeClient *claude.Client) *Services {
	// Initialize agent system
	messageBus := agents.NewMessageBus()
	agentRegistry := agents.NewAgentRegistry(messageBus)
	
	// Create agents
	searchAgent := agents.NewSearchAgent(claudeClient, messageBus)
	
	// Register agents
	agentRegistry.Register(searchAgent)

	return &Services{
		Property: NewPropertyService(db, redis),
		Chat:     NewChatService(db, redis, claudeClient, agentRegistry),
		Map:      NewMapService(db),
		Agent:    NewAgentService(agentRegistry, messageBus),
		User:     NewUserService(db, redis),
	}
}