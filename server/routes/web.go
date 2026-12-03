package routes

import (
	gamehttp "app/game/delivery/http"
	"app/services"
	"go.laravel.com/config"
	"go.laravel.com/routing"
	"go.laravel.com/web"
	"net/http"
)

func Web(route *routing.Router, cfg *config.Config) {
	route.Get("/", func(*web.Request) *web.Response {
		return web.JSON(map[string]any{"name": "Protocol 106", "protocolVersion": 3, "transport": "websocket"})
	})
	route.Handle("GET /ws/{roomId}", http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		gamehttp.Socket(services.From(r.Context()).Lobby).ServeHTTP(w, r)
	}))
}
