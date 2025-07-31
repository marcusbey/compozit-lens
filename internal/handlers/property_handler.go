package handlers

import (
	"net/http"

	"compozit-spot/internal/models"

	"github.com/gin-gonic/gin"
)

// SearchProperties handles property search requests
func (h *Handlers) SearchProperties(c *gin.Context) {
	var req models.PropertySearch

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, models.APIResponse{
			Success: false,
			Error: &models.APIError{
				Code:    "INVALID_REQUEST",
				Message: "Invalid search criteria",
				Details: err.Error(),
			},
		})
		return
	}

	properties, err := h.services.Property.Search(&req)
	if err != nil {
		c.JSON(http.StatusInternalServerError, models.APIResponse{
			Success: false,
			Error: &models.APIError{
				Code:    "SEARCH_ERROR",
				Message: "Failed to search properties",
				Details: err.Error(),
			},
		})
		return
	}

	c.JSON(http.StatusOK, models.APIResponse{
		Success: true,
		Data:    properties,
		Meta: &models.Meta{
			Total: len(properties),
		},
	})
}

// GetProperty retrieves a specific property by ID
func (h *Handlers) GetProperty(c *gin.Context) {
	id := c.Param("id")

	property, err := h.services.Property.GetByID(id)
	if err != nil {
		c.JSON(http.StatusNotFound, models.APIResponse{
			Success: false,
			Error: &models.APIError{
				Code:    "PROPERTY_NOT_FOUND",
				Message: "Property not found",
			},
		})
		return
	}

	c.JSON(http.StatusOK, models.APIResponse{
		Success: true,
		Data:    property,
	})
}

