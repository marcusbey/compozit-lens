package claude

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"strings"
	"time"
)

const (
	BaseURL     = "https://api.anthropic.com/v1"
	APIVersion  = "2023-06-01"
	ModelClaude = "claude-3-5-sonnet-20241022"
)

// Client represents a Claude API client
type Client struct {
	apiKey     string
	httpClient *http.Client
	baseURL    string
}

// NewClient creates a new Claude API client
func NewClient(apiKey string) *Client {
	return &Client{
		apiKey: apiKey,
		httpClient: &http.Client{
			Timeout: 60 * time.Second,
		},
		baseURL: BaseURL,
	}
}

// Message represents a message in the conversation
type Message struct {
	Role    string `json:"role"`
	Content string `json:"content"`
}

// ChatRequest represents a request to the Claude API
type ChatRequest struct {
	Model       string    `json:"model"`
	MaxTokens   int       `json:"max_tokens"`
	Messages    []Message `json:"messages"`
	System      string    `json:"system,omitempty"`
	Temperature float64   `json:"temperature,omitempty"`
	Stream      bool      `json:"stream,omitempty"`
}

// ChatResponse represents a response from the Claude API
type ChatResponse struct {
	ID           string   `json:"id"`
	Type         string   `json:"type"`
	Role         string   `json:"role"`
	Content      []Content `json:"content"`
	Model        string   `json:"model"`
	StopReason   string   `json:"stop_reason"`
	StopSequence string   `json:"stop_sequence"`
	Usage        Usage    `json:"usage"`
}

// Content represents content in a Claude response
type Content struct {
	Type string `json:"type"`
	Text string `json:"text"`
}

// Usage represents token usage information
type Usage struct {
	InputTokens  int `json:"input_tokens"`
	OutputTokens int `json:"output_tokens"`
}

// StreamEvent represents a streaming event from Claude
type StreamEvent struct {
	Type  string      `json:"type"`
	Index int         `json:"index,omitempty"`
	Delta *StreamDelta `json:"delta,omitempty"`
}

// StreamDelta represents the delta content in a stream event
type StreamDelta struct {
	Type string `json:"type"`
	Text string `json:"text"`
}

// Chat sends a chat request to Claude API
func (c *Client) Chat(req *ChatRequest) (*ChatResponse, error) {
	if req.Model == "" {
		req.Model = ModelClaude
	}
	if req.MaxTokens == 0 {
		req.MaxTokens = 4096
	}
	if req.Temperature == 0 {
		req.Temperature = 0.7
	}

	jsonData, err := json.Marshal(req)
	if err != nil {
		return nil, fmt.Errorf("failed to marshal request: %w", err)
	}

	httpReq, err := http.NewRequest("POST", c.baseURL+"/messages", bytes.NewBuffer(jsonData))
	if err != nil {
		return nil, fmt.Errorf("failed to create request: %w", err)
	}

	httpReq.Header.Set("Content-Type", "application/json")
	httpReq.Header.Set("x-api-key", c.apiKey)
	httpReq.Header.Set("anthropic-version", APIVersion)

	resp, err := c.httpClient.Do(httpReq)
	if err != nil {
		return nil, fmt.Errorf("failed to send request: %w", err)
	}
	defer resp.Body.Close()

	body, err := io.ReadAll(resp.Body)
	if err != nil {
		return nil, fmt.Errorf("failed to read response: %w", err)
	}

	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("API request failed with status %d: %s", resp.StatusCode, string(body))
	}

	var chatResp ChatResponse
	if err := json.Unmarshal(body, &chatResp); err != nil {
		return nil, fmt.Errorf("failed to unmarshal response: %w", err)
	}

	return &chatResp, nil
}

// ChatStream sends a streaming chat request to Claude API
func (c *Client) ChatStream(req *ChatRequest) (<-chan StreamEvent, <-chan error) {
	req.Stream = true
	
	eventChan := make(chan StreamEvent)
	errorChan := make(chan error, 1)

	go func() {
		defer close(eventChan)
		defer close(errorChan)

		jsonData, err := json.Marshal(req)
		if err != nil {
			errorChan <- fmt.Errorf("failed to marshal request: %w", err)
			return
		}

		httpReq, err := http.NewRequest("POST", c.baseURL+"/messages", bytes.NewBuffer(jsonData))
		if err != nil {
			errorChan <- fmt.Errorf("failed to create request: %w", err)
			return
		}

		httpReq.Header.Set("Content-Type", "application/json")
		httpReq.Header.Set("x-api-key", c.apiKey)
		httpReq.Header.Set("anthropic-version", APIVersion)

		resp, err := c.httpClient.Do(httpReq)
		if err != nil {
			errorChan <- fmt.Errorf("failed to send request: %w", err)
			return
		}
		defer resp.Body.Close()

		if resp.StatusCode != http.StatusOK {
			body, _ := io.ReadAll(resp.Body)
			errorChan <- fmt.Errorf("API request failed with status %d: %s", resp.StatusCode, string(body))
			return
		}

		// Parse Server-Sent Events
		c.parseSSEStream(resp.Body, eventChan, errorChan)
	}()

	return eventChan, errorChan
}

// parseSSEStream parses Server-Sent Events from the response body
func (c *Client) parseSSEStream(body io.Reader, eventChan chan<- StreamEvent, errorChan chan<- error) {
	reader := io.Reader(body)
	buffer := make([]byte, 4096)
	var leftover []byte

	for {
		n, err := reader.Read(buffer)
		if err != nil && err != io.EOF {
			errorChan <- fmt.Errorf("failed to read stream: %w", err)
			return
		}

		if n == 0 {
			break
		}

		data := append(leftover, buffer[:n]...)
		lines := strings.Split(string(data), "\n")
		
		// Keep the last line as leftover (might be incomplete)
		leftover = []byte(lines[len(lines)-1])
		lines = lines[:len(lines)-1]

		for _, line := range lines {
			line = strings.TrimSpace(line)
			if strings.HasPrefix(line, "data: ") {
				jsonData := strings.TrimPrefix(line, "data: ")
				if jsonData == "[DONE]" {
					return
				}

				var event StreamEvent
				if err := json.Unmarshal([]byte(jsonData), &event); err == nil {
					eventChan <- event
				}
			}
		}

		if err == io.EOF {
			break
		}
	}
}

// GenerateEmbedding generates embeddings for the given text (placeholder)
// Note: Claude API doesn't provide embeddings yet, so this would use another service
func (c *Client) GenerateEmbedding(text string) ([]float32, error) {
	// This is a placeholder - you would use another service like OpenAI or a local model
	// for embeddings until Claude provides this functionality
	return nil, fmt.Errorf("embedding generation not implemented - use alternative service")
}