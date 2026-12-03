package memory

import (
	"context"
	"errors"
	"sync"

	"app/game/domain/entity"
)

var (
	ErrRoomAlreadyExists = errors.New("room already exists")
	ErrRoomNotFound      = errors.New("room not found")
)

type InMemoryRoomStore struct {
	mu    sync.RWMutex
	rooms map[string]*entity.Room
}

func NewInMemoryRoomStore() *InMemoryRoomStore {
	return &InMemoryRoomStore{
		rooms: make(map[string]*entity.Room, 64),
	}
}

func (s *InMemoryRoomStore) Create(_ context.Context, room *entity.Room) error {
	s.mu.Lock()
	defer s.mu.Unlock()

	if _, exists := s.rooms[room.ID]; exists {
		return ErrRoomAlreadyExists
	}
	s.rooms[room.ID] = room
	return nil
}

func (s *InMemoryRoomStore) GetByID(_ context.Context, id string) (*entity.Room, error) {
	s.mu.RLock()
	defer s.mu.RUnlock()

	room, exists := s.rooms[id]
	if !exists {
		return nil, ErrRoomNotFound
	}
	return room, nil
}

func (s *InMemoryRoomStore) ListPublic(_ context.Context) ([]*entity.Room, error) {
	s.mu.RLock()
	defer s.mu.RUnlock()

	list := make([]*entity.Room, 0, len(s.rooms))
	for _, r := range s.rooms {
		list = append(list, r)
	}
	return list, nil
}

func (s *InMemoryRoomStore) Delete(_ context.Context, id string) error {
	s.mu.Lock()
	defer s.mu.Unlock()

	delete(s.rooms, id)
	return nil
}

func (s *InMemoryRoomStore) Count(_ context.Context) int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return len(s.rooms)
}
