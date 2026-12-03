package routes

import (
	"app/game/domain/entity"
	"app/handlers/rooms"
	laravel "go.laravel.com"
	"go.laravel.com/config"
	"go.laravel.com/routing"
	"go.laravel.com/web"
)

func API(route *routing.Router, cfg *config.Config) {
	route.Get("/version", version)
	route.Get("/health", func(*web.Request) *web.Response {
		return web.JSON(map[string]any{"status": "ok", "tickRate": entity.TickRate, "protocolVersion": 3})
	})
	route.Get("/rooms", rooms.Index)
	route.Post("/rooms", rooms.Store)
}

func version(*web.Request) *web.Response {
	return web.JSON(map[string]string{"laravel": laravel.Version})
}
