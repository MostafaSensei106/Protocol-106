package repository

import (
	"context"

	"app/game/domain/entity"
)

type RoomRepository interface {
	Create(ctx context.Context, room *entity.Room) error
	GetByID(ctx context.Context, id string) (*entity.Room, error)
	ListPublic(ctx context.Context) ([]*entity.Room, error)
	Delete(ctx context.Context, id string) error
	Count(ctx context.Context) int
}

type MapRepository interface {
	LoadMap(mapName string) (*entity.GameMap, error)
	AvailableMaps() []string
}
