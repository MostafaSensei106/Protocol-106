package services

import (
	"app/game/infrastructure/maploader"
	"app/game/infrastructure/memory"
	"app/game/usecase/lobby"
	"context"

	laravel "go.laravel.com"
	"go.laravel.com/config"
)

type Services struct {
	Lobby  *lobby.LobbyService
	cancel context.CancelFunc
}

func New(env *config.Env, app *laravel.App) Services {
	ctx, cancel := context.WithCancel(context.Background())
	return Services{Lobby: lobby.NewLobbyService(ctx, memory.NewInMemoryRoomStore(), maploader.NewEmbeddedMapLoader(nil)), cancel: cancel}
}

func From(ctx context.Context) *Services {
	return laravel.ServicesOf[*Services](ctx)
}

func (s *Services) Close() {
	s.cancel()
	s.Lobby.Close()
}
