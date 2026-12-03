package engine

import (
	"fmt"
	"math"
	"math/rand/v2"
	"sort"

	"app/game/domain/entity"
	"app/game/domain/valueobject"
)

type HitEvent struct {
	ShotID     string
	AttackerID string
	VictimID   string
	WeaponID   valueobject.WeaponID
	Damage     int
	Killed     bool
	Wallbang   bool
	HitPos     valueobject.Vec3
}

type TraceSegment struct {
	ShooterID string
	ShotID    string
	Tick      uint64
	Start     valueobject.Vec3
	End       valueobject.Vec3
	WeaponID  valueobject.WeaponID
}

type rayHit struct {
	distance float64
	isWall   bool
	wall     entity.Wall
	player   *entity.Player
	point    valueobject.Vec3
}

func FireWeapon(shooter *entity.Player, clientTick uint64, room *entity.Room) ([]TraceSegment, []HitEvent) {
	wep := shooter.Loadout.ActiveWeapon()
	spec, ok := valueobject.GetWeaponSpec(wep.ID)
	if !ok || !shooter.IsAlive {
		return nil, nil
	}

	// Check cooldown & reload state
	if room.CurrentTick < shooter.NextAttackTick || shooter.ReloadFinishTick > 0 {
		return nil, nil
	}

	// Handle Firearm ammo
	if spec.IsFirearm() {
		if wep.ClipAmmo == 0 {
			StartReload(shooter, room.CurrentTick)
			return nil, nil
		}
		wep.ClipAmmo--
	}

	// Recoil buildup reset if enough ticks passed since last shot
	if room.CurrentTick-shooter.LastShotTick > uint64(spec.CycleTicks*2) {
		shooter.ConsecutiveShots = 0
	}
	shooter.ConsecutiveShots++
	shooter.LastShotTick = room.CurrentTick
	shooter.NextAttackTick = room.CurrentTick + uint64(spec.CycleTicks)

	// Calculate total spread (Base + Movement penalty + Recoil accumulation)
	speedRatio := shooter.Vel.Length() / spec.MaxSpeed
	spread := spec.BaseSpread + (spec.MoveSpread * speedRatio) + (float64(shooter.ConsecutiveShots-1) * spec.RecoilPunch * 0.35)
	if shooter.IsWalking {
		spread *= 0.65
	}

	pelletCount := int(spec.BulletsPerShot)
	if pelletCount == 0 {
		pelletCount = 1
	}

	traces := make([]TraceSegment, 0, pelletCount)
	hits := make([]HitEvent, 0, pelletCount)

	// Clamp clientTick to valid lag compensation window (max 1 second / 64 ticks)
	rewindTick := clientTick
	if room.CurrentTick > entity.LagHistoryCapacity && rewindTick < room.CurrentTick-entity.LagHistoryCapacity {
		rewindTick = room.CurrentTick - entity.LagHistoryCapacity
	}
	if rewindTick > room.CurrentTick {
		rewindTick = room.CurrentTick
	}

	for pIdx := 0; pIdx < pelletCount; pIdx++ {
		angleOffset := (rand.Float64()*2.0 - 1.0) * spread
		shotAngle := shooter.AimAngle + angleOffset
		dir := valueobject.Direction(shotAngle, shooter.AimPitch+(rand.Float64()*2-1)*spread)
		origin := shooter.Pos.Add(dir.Scale(entity.PlayerRadius + 2.0))

		trace, pelletHits := traceBulletRay(shooter, origin, dir, spec, rewindTick, room)
		traces = append(traces, trace)
		hits = append(hits, pelletHits...)
	}

	return traces, hits
}

func traceBulletRay(
	shooter *entity.Player,
	origin, dir valueobject.Vec3,
	spec valueobject.WeaponSpecification,
	rewindTick uint64,
	room *entity.Room,
) (TraceSegment, []HitEvent) {
	endPoint := origin.Add(dir.Scale(spec.MaxRange))
	minX := math.Min(origin.X, endPoint.X)
	minY := math.Min(origin.Y, endPoint.Y)
	maxX := math.Max(origin.X, endPoint.X)
	maxY := math.Max(origin.Y, endPoint.Y)

	var candidates []rayHit

	// 1. Collect all wall intersections along ray bounding box
	room.Map.QueryWallsInBounds(minX, minY, maxX, maxY, func(w entity.Wall) bool {
		if dist, hitPt, ok := intersectRayAABB(origin, dir, w, spec.MaxRange); ok {
			candidates = append(candidates, rayHit{
				distance: dist,
				isWall:   true,
				wall:     w,
				point:    hitPt,
			})
		}
		return true
	})

	// 2. Collect all player intersections using Lag-Compensated positions
	for _, target := range room.Players {
		if target.ID == shooter.ID || !target.IsAlive {
			continue
		}
		if !room.Rules.FriendlyFire && target.Team == shooter.Team {
			continue
		}
		historicalPos, wasAlive := target.GetPositionAtTick(rewindTick)
		if !wasAlive {
			continue
		}
		if dist, hitPt, ok := intersectRaySphere(origin, dir, historicalPos, entity.PlayerRadius, spec.MaxRange); ok {
			candidates = append(candidates, rayHit{
				distance: dist,
				isWall:   false,
				player:   target,
				point:    hitPt,
			})
		}
	}

	// Sort intersections nearest to farthest
	sort.Slice(candidates, func(i, j int) bool {
		return candidates[i].distance < candidates[j].distance
	})

	remainingPen := spec.PenetrationPower
	damageMultiplier := 1.0
	wallbanged := false
	finalPos := endPoint
	var hits []HitEvent

	for _, c := range candidates {
		if c.isWall {
			if c.wall.Material == entity.MaterialSolid || remainingPen == 0 || c.wall.Thickness > spec.PenetrationDepth {
				finalPos = c.point
				break
			}
			// Bullet pierces wall with energy loss
			remainingPen--
			wallbanged = true
			penLoss := 1.0 - (c.wall.Thickness / (spec.PenetrationDepth * 1.5))
			if penLoss < 0.2 {
				penLoss = 0.2
			}
			damageMultiplier *= penLoss
		} else {
			// Player hit!
			effectiveSpec := spec
			effectiveSpec.Damage *= damageMultiplier
			died, actualDmg := c.player.ApplyDamage(effectiveSpec, c.distance)
			if actualDmg > 0 {
				hits = append(hits, HitEvent{
					ShotID:     fmt.Sprintf("%s:%d", shooter.ID, room.CurrentTick),
					AttackerID: shooter.ID,
					VictimID:   c.player.ID,
					WeaponID:   spec.ID,
					Damage:     actualDmg,
					Killed:     died,
					Wallbang:   wallbanged,
					HitPos:     c.point,
				})
				if died {
					shooter.Kills++
					shooter.Money = min(entity.MaxPlayerMoney, shooter.Money+spec.KillReward)
				}
			}
			// Bullets stop on body impact unless AWP/Scout with high pen
			if spec.ID != valueobject.WeaponAWP && spec.ID != valueobject.WeaponScout {
				finalPos = c.point
				break
			}
			damageMultiplier *= 0.65
		}
	}

	return TraceSegment{ShooterID: shooter.ID, ShotID: fmt.Sprintf("%s:%d", shooter.ID, room.CurrentTick), Tick: room.CurrentTick, Start: origin, End: finalPos, WeaponID: spec.ID}, hits
}

func HasLineOfSight(from, to valueobject.Vec3, room *entity.Room) bool {
	delta := to.Sub(from)
	dist := delta.Length()
	if dist <= 1.0 {
		return true
	}
	dir := delta.Scale(1.0 / dist)

	// 1. Check active smoke clouds
	for _, smoke := range room.ActiveSmokes {
		if _, _, blocked := intersectRaySphere(from, dir, smoke.Pos, smoke.Radius, dist); blocked {
			return false
		}
	}

	// 2. Check map walls that block Line of Sight
	minX := math.Min(from.X, to.X)
	minY := math.Min(from.Y, to.Y)
	maxX := math.Max(from.X, to.X)
	maxY := math.Max(from.Y, to.Y)

	blocked := false
	room.Map.QueryWallsInBounds(minX, minY, maxX, maxY, func(w entity.Wall) bool {
		if !w.BlocksLOS {
			return true
		}
		if _, _, hit := intersectRayAABB(from, dir, w, dist); hit {
			blocked = true
			return false
		}
		return true
	})

	return !blocked
}

func StartReload(p *entity.Player, currentTick uint64) {
	wep := p.Loadout.ActiveWeapon()
	spec, ok := valueobject.GetWeaponSpec(wep.ID)
	if !ok || !spec.IsFirearm() || p.ReloadFinishTick > 0 {
		return
	}
	if wep.ClipAmmo >= spec.MagazineSize || wep.ReserveAmmo == 0 {
		return
	}
	p.ReloadFinishTick = currentTick + uint64(spec.ReloadTicks)
}

func intersectRayAABB(origin, dir valueobject.Vec3, w entity.Wall, maxDist float64) (float64, valueobject.Vec3, bool) {
	near, far := 0.0, maxDist
	for _, axis := range [][4]float64{{origin.X, dir.X, w.MinX, w.MaxX}, {origin.Y, dir.Y, w.MinY, w.MaxY}, {origin.Z, dir.Z, w.MinZ, w.MaxZ}} {
		if math.Abs(axis[1]) < 1e-12 {
			if axis[0] < axis[2] || axis[0] > axis[3] {
				return 0, valueobject.Vec3{}, false
			}
			continue
		}
		a, b := (axis[2]-axis[0])/axis[1], (axis[3]-axis[0])/axis[1]
		if a > b {
			a, b = b, a
		}
		near = math.Max(near, a)
		far = math.Min(far, b)
		if near > far {
			return 0, valueobject.Vec3{}, false
		}
	}
	return near, origin.Add(dir.Scale(near)), true
}

func intersectRaySphere(origin, dir, center valueobject.Vec3, radius, maxDist float64) (float64, valueobject.Vec3, bool) {
	oc := origin.Sub(center)
	b := oc.Dot(dir)
	c := oc.Dot(oc) - radius*radius
	discriminant := b*b - c
	if discriminant < 0 {
		return 0, valueobject.Vec3{}, false
	}
	t := math.Max(0, -b-math.Sqrt(discriminant))
	if c > 0 && -b+math.Sqrt(discriminant) < 0 || t > maxDist {
		return 0, valueobject.Vec3{}, false
	}
	return t, origin.Add(dir.Scale(t)), true
}
