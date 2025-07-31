package agents

import (
	"context"
	"encoding/json"
	"fmt"
	"strings"
	"time"

	"compozit-spot/internal/models"
	"compozit-spot/pkg/claude"
)

// SearchAgent handles natural language processing for property searches
type SearchAgent struct {
	*BaseAgent
}

// NewSearchAgent creates a new search agent
func NewSearchAgent(claudeClient *claude.Client, bus AgentBus) *SearchAgent {
	return &SearchAgent{
		BaseAgent: NewBaseAgent(SearchAgentType, claudeClient, bus),
	}
}

// Initialize initializes the search agent
func (sa *SearchAgent) Initialize() error {
	return nil
}

// Shutdown shuts down the search agent
func (sa *SearchAgent) Shutdown() error {
	return nil
}

// Process processes a message and returns a response
func (sa *SearchAgent) Process(ctx context.Context, message *AgentMessage) (*AgentResponse, error) {
	switch message.Type {
	case "parse_query":
		return sa.parseQuery(ctx, message)
	case "refine_search":
		return sa.refineSearch(ctx, message)
	default:
		return nil, fmt.Errorf("unsupported message type: %s", message.Type)
	}
}

// parseQuery parses a natural language query into structured search criteria
func (sa *SearchAgent) parseQuery(ctx context.Context, message *AgentMessage) (*AgentResponse, error) {
	query, ok := message.Payload["query"].(string)
	if !ok {
		return sa.errorResponse(message.RequestID, "query field is required and must be a string")
	}

	systemPrompt := sa.buildParseQuerySystemPrompt(message.Language)
	
	response, err := sa.SendMessage(ctx, systemPrompt, query, message.Language)
	if err != nil {
		return sa.errorResponse(message.RequestID, fmt.Sprintf("failed to process query: %v", err))
	}

	// Extract the text content from Claude's response
	var content string
	if len(response.Content) > 0 {
		content = response.Content[0].Text
	}

	// Parse the structured response
	searchCriteria, err := sa.parseSearchCriteria(content)
	if err != nil {
		return sa.errorResponse(message.RequestID, fmt.Sprintf("failed to parse search criteria: %v", err))
	}

	// Create response data
	responseData := map[string]interface{}{
		"search_criteria": searchCriteria,
		"original_query":  query,
		"confidence":      sa.calculateConfidence(content),
	}

	// Create actions for other agents
	actions := []AgentAction{
		{
			Type:   "search_properties",
			Target: "property",
			Payload: map[string]interface{}{
				"criteria": searchCriteria,
			},
		},
	}

	return &AgentResponse{
		ID:        message.ID,
		AgentID:   sa.GetID(),
		RequestID: message.RequestID,
		Success:   true,
		Data:      responseData,
		Actions:   actions,
		Timestamp: time.Now(),
	}, nil
}

// refineSearch refines an existing search based on user feedback
func (sa *SearchAgent) refineSearch(ctx context.Context, message *AgentMessage) (*AgentResponse, error) {
	feedback, ok := message.Payload["feedback"].(string)
	if !ok {
		return sa.errorResponse(message.RequestID, "feedback field is required")
	}

	previousCriteria, ok := message.Payload["previous_criteria"].(map[string]interface{})
	if !ok {
		return sa.errorResponse(message.RequestID, "previous_criteria field is required")
	}

	systemPrompt := sa.buildRefineSearchSystemPrompt(message.Language)
	
	// Build context message
	userMessage := fmt.Sprintf(`
Previous search criteria: %s

User feedback: %s

Please provide refined search criteria based on this feedback.
`, sa.formatCriteriaForPrompt(previousCriteria), feedback)

	response, err := sa.SendMessage(ctx, systemPrompt, userMessage, message.Language)
	if err != nil {
		return sa.errorResponse(message.RequestID, fmt.Sprintf("failed to refine search: %v", err))
	}

	// Extract and parse refined criteria
	var content string
	if len(response.Content) > 0 {
		content = response.Content[0].Text
	}

	refinedCriteria, err := sa.parseSearchCriteria(content)
	if err != nil {
		return sa.errorResponse(message.RequestID, fmt.Sprintf("failed to parse refined criteria: %v", err))
	}

	responseData := map[string]interface{}{
		"refined_criteria": refinedCriteria,
		"feedback":         feedback,
		"confidence":       sa.calculateConfidence(content),
	}

	actions := []AgentAction{
		{
			Type:   "search_properties",
			Target: "property",
			Payload: map[string]interface{}{
				"criteria": refinedCriteria,
			},
		},
	}

	return &AgentResponse{
		ID:        message.ID,
		AgentID:   sa.GetID(),
		RequestID: message.RequestID,
		Success:   true,
		Data:      responseData,
		Actions:   actions,
		Timestamp: time.Now(),
	}, nil
}

// buildParseQuerySystemPrompt builds the system prompt for parsing queries
func (sa *SearchAgent) buildParseQuerySystemPrompt(language string) string {
	basePrompt := `You are a specialized AI agent for parsing real estate search queries in Canada. Your job is to extract structured search criteria from natural language queries.

Extract the following information from user queries:
- Location (city, province, region, or geographic bounds)
- Property type (land, house, condo, commercial, etc.)
- Price range (minimum and maximum)
- Size requirements (square footage, acreage)
- Features and amenities
- Exclusions (what to avoid)

Always respond with a JSON object containing:
{
  "location": {
    "city": "string or null",
    "province": "string or null", 
    "bounds": {"north": float, "south": float, "east": float, "west": float} or null
  },
  "property_types": ["array of strings"],
  "price_range": {"min": float or null, "max": float or null},
  "size_range": {"min": float or null, "max": float or null, "unit": "sqft or acres"},
  "features": ["array of required features"],
  "exclude_risks": ["array of risks to avoid like flood, fire"],
  "confidence": float between 0 and 1,
  "interpretation": "human readable interpretation of the query"
}

Handle ambiguous queries by making reasonable assumptions and noting them in the interpretation.`

	if language == "fr" {
		return basePrompt + "\n\nRespond in French and handle French property terminology."
	}
	return basePrompt
}

// buildRefineSearchSystemPrompt builds the system prompt for refining searches
func (sa *SearchAgent) buildRefineSearchSystemPrompt(language string) string {
	basePrompt := `You are refining real estate search criteria based on user feedback. 

Given previous search criteria and user feedback, provide updated criteria that better match the user's intent.

Consider:
- If the user says "too expensive", lower the price range
- If they want "bigger", increase size requirements
- If they mention new features, add them to the criteria
- If they want different locations, update the location filters

Respond with the same JSON format as the initial search, but with refined values.`

	if language == "fr" {
		return basePrompt + "\n\nRespond in French."
	}
	return basePrompt
}

// parseSearchCriteria parses the search criteria from Claude's response
func (sa *SearchAgent) parseSearchCriteria(content string) (*models.PropertySearch, error) {
	// Extract JSON from the response (handle cases where there's additional text)
	start := strings.Index(content, "{")
	end := strings.LastIndex(content, "}") + 1
	
	if start == -1 || end <= start {
		return nil, fmt.Errorf("no valid JSON found in response")
	}
	
	jsonStr := content[start:end]
	
	var parsed struct {
		Location struct {
			City     *string            `json:"city"`
			Province *string            `json:"province"`
			Bounds   *models.GeoBounds  `json:"bounds"`
		} `json:"location"`
		PropertyTypes []string `json:"property_types"`
		PriceRange    *struct {
			Min *float64 `json:"min"`
			Max *float64 `json:"max"`
		} `json:"price_range"`
		SizeRange *struct {
			Min  *float64 `json:"min"`
			Max  *float64 `json:"max"`
			Unit string   `json:"unit"`
		} `json:"size_range"`
		Features     []string `json:"features"`
		ExcludeRisks []string `json:"exclude_risks"`
		Confidence   float64  `json:"confidence"`
		Interpretation string `json:"interpretation"`
	}
	
	if err := json.Unmarshal([]byte(jsonStr), &parsed); err != nil {
		return nil, fmt.Errorf("failed to unmarshal JSON: %w", err)
	}
	
	// Convert to PropertySearch model
	search := &models.PropertySearch{
		PropertyTypes: parsed.PropertyTypes,
		Features:      parsed.Features,
		ExcludeRisks:  parsed.ExcludeRisks,
		Limit:         50, // Default limit
	}
	
	// Set bounds
	if parsed.Location.Bounds != nil {
		search.Bounds = parsed.Location.Bounds
	}
	
	// Set price range
	if parsed.PriceRange != nil {
		search.PriceRange = &models.PriceRange{
			Min: parsed.PriceRange.Min,
			Max: parsed.PriceRange.Max,
		}
	}
	
	// Set size range
	if parsed.SizeRange != nil {
		search.SizeRange = &models.SizeRange{
			Min: parsed.SizeRange.Min,
			Max: parsed.SizeRange.Max,
		}
	}
	
	return search, nil
}

// calculateConfidence calculates confidence score based on response quality
func (sa *SearchAgent) calculateConfidence(content string) float64 {
	// Simple heuristic - could be improved with ML
	score := 0.5 // Base score
	
	if strings.Contains(content, "confidence") {
		score += 0.2
	}
	if strings.Contains(content, "interpretation") {
		score += 0.1
	}
	if len(content) > 100 {
		score += 0.1
	}
	if score > 1.0 {
		score = 1.0
	}
	
	return score
}

// formatCriteriaForPrompt formats criteria for inclusion in prompts
func (sa *SearchAgent) formatCriteriaForPrompt(criteria map[string]interface{}) string {
	data, _ := json.MarshalIndent(criteria, "", "  ")
	return string(data)
}

// errorResponse creates an error response
func (sa *SearchAgent) errorResponse(requestID, error string) (*AgentResponse, error) {
	return &AgentResponse{
		ID:        "",
		AgentID:   sa.GetID(),
		RequestID: requestID,
		Success:   false,
		Error:     error,
		Timestamp: time.Now(),
	}, nil
}