package handlers

import (
	"net/http"
	"strconv"

	"compozit-spot/internal/models"

	"github.com/gin-gonic/gin"
)

// GetMapTiles handles map tile requests
func (h *Handlers) GetMapTiles(c *gin.Context) {
	z, err := strconv.Atoi(c.Param("z"))
	if err != nil {
		c.JSON(http.StatusBadRequest, models.APIResponse{
			Success: false,
			Error: &models.APIError{
				Code:    "INVALID_ZOOM",
				Message: "Invalid zoom level",
			},
		})
		return
	}

	x, err := strconv.Atoi(c.Param("x"))
	if err != nil {
		c.JSON(http.StatusBadRequest, models.APIResponse{
			Success: false,
			Error: &models.APIError{
				Code:    "INVALID_X",
				Message: "Invalid X coordinate",
			},
		})
		return
	}

	y, err := strconv.Atoi(c.Param("y"))
	if err != nil {
		c.JSON(http.StatusBadRequest, models.APIResponse{
			Success: false,
			Error: &models.APIError{
				Code:    "INVALID_Y",
				Message: "Invalid Y coordinate",
			},
		})
		return
	}

	tileData, err := h.services.Map.GetMapTiles(z, x, y)
	if err != nil {
		c.JSON(http.StatusInternalServerError, models.APIResponse{
			Success: false,
			Error: &models.APIError{
				Code:    "TILE_ERROR",
				Message: "Failed to get map tile",
				Details: err.Error(),
			},
		})
		return
	}

	c.Header("Content-Type", "image/png")
	c.Data(http.StatusOK, "image/png", tileData)
}

// GetEnvironmentalData handles environmental data requests
func (h *Handlers) GetEnvironmentalData(c *gin.Context) {
	latStr := c.Param("lat")
	lngStr := c.Param("lng")

	lat, err := strconv.ParseFloat(latStr, 64)
	if err != nil {
		c.JSON(http.StatusBadRequest, models.APIResponse{
			Success: false,
			Error: &models.APIError{
				Code:    "INVALID_LATITUDE",
				Message: "Invalid latitude",
			},
		})
		return
	}

	lng, err := strconv.ParseFloat(lngStr, 64)
	if err != nil {
		c.JSON(http.StatusBadRequest, models.APIResponse{
			Success: false,
			Error: &models.APIError{
				Code:    "INVALID_LONGITUDE",
				Message: "Invalid longitude",
			},
		})
		return
	}

	envData, err := h.services.Map.GetEnvironmentalData(lat, lng)
	if err != nil {
		c.JSON(http.StatusInternalServerError, models.APIResponse{
			Success: false,
			Error: &models.APIError{
				Code:    "ENVIRONMENTAL_ERROR",
				Message: "Failed to get environmental data",
				Details: err.Error(),
			},
		})
		return
	}

	c.JSON(http.StatusOK, models.APIResponse{
		Success: true,
		Data:    envData,
	})
}

// ViewportRequest represents the request for properties in a viewport
type ViewportRequest struct {
	Bounds struct {
		North float64 `json:"north"`
		South float64 `json:"south"`
		East  float64 `json:"east"`
		West  float64 `json:"west"`
	} `json:"bounds"`
	Zoom    float64                `json:"zoom"`
	Filters map[string]interface{} `json:"filters"`
}

// ViewportResponse represents the response with properties and stats
type ViewportResponse struct {
	Points   []models.Property     `json:"points"`
	Polygons []models.GeoJSONFeature `json:"polygons,omitempty"`
	Stats    ViewportStats         `json:"stats"`
}

// ViewportStats contains statistics about properties in viewport
type ViewportStats struct {
	TotalCount     int `json:"total_count"`
	AvailableCount int `json:"available_count"`
	SoldCount      int `json:"sold_count"`
	PendingCount   int `json:"pending_count"`
	ReservedCount  int `json:"reserved_count"`
}

// GetPropertiesInViewport handles POST /api/v1/properties/viewport
func (h *Handlers) GetPropertiesInViewport(c *gin.Context) {
	var req ViewportRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, models.APIResponse{
			Success: false,
			Error: &models.APIError{
				Code:    "INVALID_REQUEST",
				Message: "Invalid request body",
				Details: err.Error(),
			},
		})
		return
	}

	// Validate bounds
	if req.Bounds.North <= req.Bounds.South || req.Bounds.East <= req.Bounds.West {
		c.JSON(http.StatusBadRequest, models.APIResponse{
			Success: false,
			Error: &models.APIError{
				Code:    "INVALID_BOUNDS",
				Message: "Invalid geographic bounds",
			},
		})
		return
	}

	// Get properties within bounds
	properties, err := h.services.Property.GetPropertiesInBounds(
		req.Bounds.South, req.Bounds.North,
		req.Bounds.West, req.Bounds.East,
		req.Filters,
	)
	if err != nil {
		c.JSON(http.StatusInternalServerError, models.APIResponse{
			Success: false,
			Error: &models.APIError{
				Code:    "QUERY_ERROR",
				Message: "Failed to fetch properties",
				Details: err.Error(),
			},
		})
		return
	}

	// Get property boundaries for high zoom levels
	var polygons []models.GeoJSONFeature
	if req.Zoom >= 16 {
		polygons, err = h.services.Property.GetPropertyBoundaries(
			req.Bounds.South, req.Bounds.North,
			req.Bounds.West, req.Bounds.East,
			req.Filters,
		)
		if err != nil {
			// Log error but don't fail the request
			// polygons will remain empty
		}
	}

	// Calculate viewport statistics
	stats := h.calculateViewportStats(properties)

	response := ViewportResponse{
		Points:   properties,
		Polygons: polygons,
		Stats:    stats,
	}

	c.JSON(http.StatusOK, models.APIResponse{
		Success: true,
		Data:    response,
	})
}

// GetPropertiesNearPoint handles POST /api/v1/properties/search/nearby
func (h *Handlers) GetPropertiesNearPoint(c *gin.Context) {
	var req struct {
		Latitude  float64                `json:"latitude"`
		Longitude float64                `json:"longitude"`
		Radius    float64                `json:"radius"` // in kilometers
		Limit     int                    `json:"limit"`
		Filters   map[string]interface{} `json:"filters"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, models.APIResponse{
			Success: false,
			Error: &models.APIError{
				Code:    "INVALID_REQUEST",
				Message: "Invalid request body",
				Details: err.Error(),
			},
		})
		return
	}

	// Set defaults
	if req.Radius == 0 {
		req.Radius = 10 // 10km default
	}
	if req.Limit == 0 {
		req.Limit = 50 // 50 properties default
	}

	properties, err := h.services.Property.GetPropertiesNearPoint(
		req.Latitude, req.Longitude, req.Radius, req.Limit, req.Filters,
	)
	if err != nil {
		c.JSON(http.StatusInternalServerError, models.APIResponse{
			Success: false,
			Error: &models.APIError{
				Code:    "SEARCH_ERROR",
				Message: "Failed to search nearby properties",
				Details: err.Error(),
			},
		})
		return
	}

	c.JSON(http.StatusOK, models.APIResponse{
		Success: true,
		Data:    properties,
		Meta: &models.Meta{
			Count: len(properties),
		},
	})
}

// calculateViewportStats computes statistics for properties in viewport
func (h *Handlers) calculateViewportStats(properties []models.Property) ViewportStats {
	stats := ViewportStats{TotalCount: len(properties)}
	
	for _, prop := range properties {
		switch prop.Status {
		case "available":
			stats.AvailableCount++
		case "sold":
			stats.SoldCount++
		case "pending":
			stats.PendingCount++
		case "reserved":
			stats.ReservedCount++
		}
	}
	
	return stats
}