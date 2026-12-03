package engine

import (
	"math"

	"app/game/domain/entity"
	"app/game/domain/valueobject"
)

const (
	GroundAcceleration = 1800.0 // Units/sec^2
	GroundFriction     = 10.0   // Friction damping factor
	StopSpeed          = 80.0
)

func StepPlayerMovement(p *entity.Player, input entity.PlayerInput, room *entity.Room, dt float64) {
	if !p.IsAlive {
		return
	}

	p.AimAngle = input.AimAngle
	p.AimPitch = math.Max(-math.Pi/2, math.Min(math.Pi/2, input.AimPitch))
	p.IsWalking = input.IsWalking
	p.LastProcessedSeq = input.Seq

	// During FreezeTime, players can aim and buy, but cannot move
	if room.Phase == entity.PhaseFreezeTime || room.Phase == entity.PhaseRoundEnd || room.Phase == entity.PhaseMatchOver {
		p.Vel = valueobject.Vec3{}
		return
	}

	// Determine max speed based on currently held weapon
	activeWep := p.Loadout.ActiveWeapon()
	spec, ok := valueobject.GetWeaponSpec(activeWep.ID)
	maxSpeed := 250.0
	if ok {
		maxSpeed = spec.MaxSpeed
	}
	if p.IsWalking {
		maxSpeed *= entity.WalkSpeedFactor
	}

	// Apply friction
	speed := p.Vel.Length()
	if speed > 0 {
		control := speed
		if control < StopSpeed {
			control = StopSpeed
		}
		drop := control * GroundFriction * dt
		newSpeed := speed - drop
		if newSpeed < 0 {
			newSpeed = 0
		}
		p.Vel = p.Vel.Scale(newSpeed / speed)
	}

	// Desired movement direction
	wishDir := valueobject.Vec3{X: input.MoveX, Y: input.MoveY, Z: input.MoveZ}
	if wishDir.Length() > 1.0 {
		wishDir = wishDir.Normalize()
	}

	// Accelerate toward wishDir
	if wishDir.Length() > 0 {
		currentSpeed := p.Vel.Dot(wishDir)
		addSpeed := maxSpeed - currentSpeed
		if addSpeed > 0 {
			accelSpeed := GroundAcceleration * dt
			if accelSpeed > addSpeed {
				accelSpeed = addSpeed
			}
			p.Vel = p.Vel.Add(wishDir.Scale(accelSpeed))
		}
	}

	// Clamp velocity to maxSpeed
	if p.Vel.Length() > maxSpeed {
		p.Vel = p.Vel.Normalize().Scale(maxSpeed)
	}

	// Integrate position
	p.Pos = p.Pos.Add(p.Vel.Scale(dt))

	// Resolve Player-vs-Player soft collision
	for _, other := range room.Players {
		if other.ID == p.ID || !other.IsAlive {
			continue
		}
		delta := p.Pos.Sub(other.Pos)
		dist := delta.Length()
		minDist := entity.PlayerRadius * 2.0
		if dist > 0 && dist < minDist {
			overlap := (minDist - dist) * 0.5
			push := delta.Scale(overlap / dist)
			p.Pos = p.Pos.Add(push)
			other.Pos = other.Pos.Sub(push)
		}
	}

	// Resolve Circle-vs-AABB Wall collisions using Spatial Hash Grid (2 passes for corners)
	for pass := 0; pass < 2; pass++ {
		minX := p.Pos.X - entity.PlayerRadius - 2
		minY := p.Pos.Y - entity.PlayerRadius - 2
		maxX := p.Pos.X + entity.PlayerRadius + 2
		maxY := p.Pos.Y + entity.PlayerRadius + 2

		room.Map.QueryWallsInBounds(minX, minY, maxX, maxY, func(w entity.Wall) bool {
			resolveSphereAABB(p, w)
			return true
		})
	}

	// Clamp to map outer boundaries
	p.Pos.X = math.Max(entity.PlayerRadius, math.Min(room.Map.Width-entity.PlayerRadius, p.Pos.X))
	p.Pos.Y = math.Max(entity.PlayerRadius, math.Min(room.Map.Height-entity.PlayerRadius, p.Pos.Y))
	p.Pos.Z = math.Max(0, math.Min(room.Map.Depth-entity.PlayerRadius, p.Pos.Z))
}

func resolveSphereAABB(p *entity.Player, w entity.Wall) {
	bounds := w.Bounds()
	delta := p.Pos.Sub(bounds.ClosestPoint(p.Pos))
	dist := delta.Length()
	if dist >= entity.PlayerRadius {
		return
	}
	var normal valueobject.Vec3
	if dist == 0 {
		distances := []float64{p.Pos.X - w.MinX, w.MaxX - p.Pos.X, p.Pos.Y - w.MinY, w.MaxY - p.Pos.Y, p.Pos.Z - w.MinZ, w.MaxZ - p.Pos.Z}
		normals := []valueobject.Vec3{{X: -1}, {X: 1}, {Y: -1}, {Y: 1}, {Z: -1}, {Z: 1}}
		nearest := 0
		for i := 1; i < len(distances); i++ {
			if distances[i] < distances[nearest] {
				nearest = i
			}
		}
		normal = normals[nearest]
		p.Pos = p.Pos.Add(normal.Scale(distances[nearest] + entity.PlayerRadius))
	} else {
		normal = delta.Scale(1 / dist)
		p.Pos = p.Pos.Add(normal.Scale(entity.PlayerRadius - dist))
	}
	if vn := p.Vel.Dot(normal); vn < 0 {
		p.Vel = p.Vel.Sub(normal.Scale(vn))
	}
}
