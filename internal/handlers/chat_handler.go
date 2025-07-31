package handlers

import (
	"net/http"

	"compozit-spot/internal/models"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"github.com/gorilla/websocket"
)

var upgrader = websocket.Upgrader{
	CheckOrigin: func(r *http.Request) bool {
		return true // Allow all origins in development
	},
}

// ProcessChat handles chat message processing
func (h *Handlers) ProcessChat(c *gin.Context) {
	var req struct {
		SessionID *string `json:"session_id"`
		Message   string  `json:"message"`
		Language  string  `json:"language"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, models.APIResponse{
			Success: false,
			Error: &models.APIError{
				Code:    "INVALID_REQUEST",
				Message: "Invalid request format",
				Details: err.Error(),
			},
		})
		return
	}

	// Parse or create session ID
	var sessionID uuid.UUID
	if req.SessionID != nil {
		parsed, err := uuid.Parse(*req.SessionID)
		if err != nil {
			c.JSON(http.StatusBadRequest, models.APIResponse{
				Success: false,
				Error: &models.APIError{
					Code:    "INVALID_SESSION_ID",
					Message: "Invalid session ID format",
				},
			})
			return
		}
		sessionID = parsed
	} else {
		sessionID = uuid.New()
	}

	// Set default language
	if req.Language == "" {
		req.Language = "en"
	}

	// Process the message
	response, err := h.services.Chat.ProcessMessage(sessionID, req.Message, req.Language)
	if err != nil {
		c.JSON(http.StatusInternalServerError, models.APIResponse{
			Success: false,
			Error: &models.APIError{
				Code:    "PROCESSING_ERROR",
				Message: "Failed to process message",
				Details: err.Error(),
			},
		})
		return
	}

	c.JSON(http.StatusOK, models.APIResponse{
		Success: true,
		Data: map[string]interface{}{
			"session_id": sessionID.String(),
			"message":    response,
		},
	})
}

// WebSocketHandler handles WebSocket connections for real-time chat
func (h *Handlers) WebSocketHandler(c *gin.Context) {
	conn, err := upgrader.Upgrade(c.Writer, c.Request, nil)
	if err != nil {
		return
	}
	defer conn.Close()

	// Handle WebSocket messages
	for {
		var msg struct {
			Type      string `json:"type"`
			SessionID string `json:"session_id"`
			Message   string `json:"message"`
			Language  string `json:"language"`
		}

		if err := conn.ReadJSON(&msg); err != nil {
			break
		}

		// Process based on message type
		switch msg.Type {
		case "chat":
			sessionID, err := uuid.Parse(msg.SessionID)
			if err != nil {
				sessionID = uuid.New()
			}

			if msg.Language == "" {
				msg.Language = "en"
			}

			response, err := h.services.Chat.ProcessMessage(sessionID, msg.Message, msg.Language)
			if err != nil {
				conn.WriteJSON(map[string]interface{}{
					"type":  "error",
					"error": err.Error(),
				})
				continue
			}

			conn.WriteJSON(map[string]interface{}{
				"type":       "response",
				"session_id": sessionID.String(),
				"message":    response,
			})
		}
	}
}