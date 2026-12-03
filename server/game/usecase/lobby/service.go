package lobby

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"fmt"
	"sync"

	"app/game/delivery/ws"
	"app/game/domain/entity"
	"app/game/domain/repository"
)

type LobbyService struct {
	repo      repository.RoomRepository
	mapLoader repository.MapRepository
	hubsMu    sync.RWMutex
	hubs      map[string]*ws.RoomHub
	rootCtx   context.Context
}

func NewLobbyService(ctx context.Context, repo repository.RoomRepository, mapLoader repository.MapRepository) *LobbyService {
	return &LobbyService{
		repo:      repo,
		mapLoader: mapLoader,
		hubs:      make(map[string]*ws.RoomHub, 32),
		rootCtx:   ctx,
	}
}

func (s *LobbyService) CreateRoom(ctx context.Context, name, mapName string, rules entity.RoomRules) (*entity.Room, error) {
	if rules.Mode == "" {
		rules.Mode = "competitive"
	}
	if rules.Mode != "competitive" && rules.Mode != "training" {
		return nil, fmt.Errorf("unsupported room mode")
	}
	if rules.Mode == "training" {
		mapName = "training"
		rules.InfiniteMoney = true
		rules.FillBots = true
	}
	if mapName == "" {
		mapName = "de_dust2"
	}
	gameMap, err := s.mapLoader.LoadMap(mapName)
	if err != nil {
		return nil, err
	}

	roomID := generateShortID()
	room := entity.NewRoom(roomID, name, "", gameMap, rules)
	if err := s.repo.Create(ctx, room); err != nil {
		return nil, err
	}

	hub := ws.NewRoomHub(room)
	hub.Start(s.rootCtx)

	s.hubsMu.Lock()
	s.hubs[roomID] = hub
	s.hubsMu.Unlock()

	return room, nil
}

func (s *LobbyService) GetHub(roomID string) (*entity.Room, *ws.RoomHub, error) {
	room, err := s.repo.GetByID(context.Background(), roomID)
	if err != nil {
		return nil, nil, err
	}
	s.hubsMu.RLock()
	hub := s.hubs[roomID]
	s.hubsMu.RUnlock()
	return room, hub, nil
}

func (s *LobbyService) ListRooms(ctx context.Context) ([]*entity.Room, error) {
	return s.repo.ListPublic(ctx)
}

func generateShortID() string {
	b := make([]byte, 4)
	_, _ = rand.Read(b)
	return hex.EncodeToString(b)
}

func (s *LobbyService) Close() {
	s.hubsMu.Lock()
	defer s.hubsMu.Unlock()
	for _, hub := range s.hubs {
		hub.Stop()
	}
}
