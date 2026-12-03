package engine

import (
	"app/game/domain/entity"
	vo "app/game/domain/valueobject"
	"math"
	"testing"
)

func TestMovementUsesHeightAndClampsDiagonalSpeed(t *testing.T) {
	room, p, other := arena(t)
	other.IsAlive = false
	p.Pos = vo.Vec3{X: 100, Y: 100, Z: 100}
	start := p.Pos
	for range 64 {
		StepPlayerMovement(p, entity.PlayerInput{MoveX: 1, MoveY: 1, MoveZ: 1, AimPitch: math.Pi / 4}, room, entity.TickDurationSecs)
	}
	spec, _ := vo.GetWeaponSpec(p.Loadout.ActiveWeapon().ID)
	if p.Pos.Z <= start.Z || p.Vel.Length() > spec.MaxSpeed+1e-9 || p.AimPitch != math.Pi/4 {
		t.Fatalf("invalid 3D movement: %+v %+v", p.Pos, p.Vel)
	}
}

func TestElevatedWallBlocksOnlyIntersectingHeights(t *testing.T) {
	wall := entity.Wall{MinX: 200, MaxX: 220, MinY: 0, MaxY: 500, MinZ: 100, MaxZ: 200, BlocksLOS: true}
	room, p, _ := arena(t)
	room.Map = entity.NewGameMap("elevated", 1024, 1024, 64, []entity.Wall{wall}, nil, nil)
	if !HasLineOfSight(vo.Vec3{X: 100, Y: 100}, vo.Vec3{X: 300, Y: 100}, room) {
		t.Fatal("elevated wall blocked ray underneath")
	}
	if HasLineOfSight(vo.Vec3{X: 100, Y: 100, Z: 150}, vo.Vec3{X: 300, Y: 100, Z: 150}, room) {
		t.Fatal("ray passed through elevated wall")
	}
	p.Pos = vo.Vec3{X: 210, Y: 100, Z: 90}
	p.Vel = vo.Vec3{Z: 100}
	resolveSphereAABB(p, wall)
	if p.Pos.Z != 84 || p.Vel.Z != 0 {
		t.Fatalf("vertical collision: pos=%+v vel=%+v", p.Pos, p.Vel)
	}
}

func TestRaySphereRequiresCorrectPitch(t *testing.T) {
	origin := vo.Vec3{X: 100, Y: 100}
	target := vo.Vec3{X: 300, Y: 100, Z: 200}
	if _, _, hit := intersectRaySphere(origin, vo.Direction(0, 0), target, 16, 1000); hit {
		t.Fatal("horizontal ray hit elevated target")
	}
	if _, _, hit := intersectRaySphere(origin, vo.Direction(0, math.Pi/4), target, 16, 1000); !hit {
		t.Fatal("pitched ray missed elevated target")
	}
}
