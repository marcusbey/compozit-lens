package handlers

import (
	"net/http"

	"compozit-spot/internal/models"

	"github.com/gin-gonic/gin"
)

// HealthCheck handles health check requests
func (h *Handlers) HealthCheck(c *gin.Context) {
	c.JSON(http.StatusOK, models.APIResponse{
		Success: true,
		Data: map[string]interface{}{
			"status":  "healthy",
			"service": "compozit-spot",
			"version": "1.0.0",
		},
	})
}