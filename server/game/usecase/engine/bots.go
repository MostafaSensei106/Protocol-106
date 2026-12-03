package engine

import (
	"fmt"
	"math"
	"sort"

	"app/game/domain/entity"
	vo "app/game/domain/valueobject"
)

type botBrain struct {
	path     []vo.Vec3
	nextPlan uint64
	target   string
	seenAt   uint64
}

// synchronizeBots runs under the room lock; no bot owns a network connection.
func (s *RoomSimulator) synchronizeBots() {
	r := s.room
	humans := 0
	for _, p := range r.Players {
		if !p.IsBot {
			humans++
		}
	}
	if humans == 0 {
		for id, p := range r.Players {
			if p.IsBot {
				delete(r.Players, id)
			}
		}
		return
	}
	wanted := r.Rules.MaxPlayers - len(r.Players)
	if r.Rules.Mode == "training" {
		wanted = 3
		for _, p := range r.Players {
			if p.IsBot {
				wanted--
			}
		}
	} else if !r.Rules.FillBots {
		return
	}
	for i := 0; i < wanted; i++ {
		team := entity.TeamCounterTerrorist
		t, ct := r.TeamCounts()
		if r.Rules.Mode != "training" && t <= ct {
			team = entity.TeamTerrorist
		}
		serial := r.NextEntityID()
		id := fmt.Sprintf("bot%013x", serial)
		pos := r.Map.CTSpawns[ct%len(r.Map.CTSpawns)]
		if team == entity.TeamTerrorist {
			pos = r.Map.TSpawns[t%len(r.Map.TSpawns)]
		}
		name := fmt.Sprintf("BOT %s", []string{"Viper", "Atlas", "Ghost", "Rook"}[serial%4])
		if r.Rules.Mode == "training" {
			name = fmt.Sprintf("TARGET %d", serial)
		}
		p := entity.NewPlayer(id, name, team, pos)
		p.IsBot = true
		if r.Rules.Mode != "training" {
			armBot(p)
		}
		r.Players[id] = p
	}
	for id := range s.inputBuffer {
		if _, ok := r.Players[id]; !ok {
			delete(s.inputBuffer, id)
			delete(s.brains, id)
		}
	}
}

func armBot(p *entity.Player) {
	id := vo.WeaponAK47
	if p.Team == entity.TeamCounterTerrorist {
		id = vo.WeaponM4A1
	}
	spec, _ := vo.GetWeaponSpec(id)
	p.Loadout.Primary = &entity.WeaponInstance{ID: id, ClipAmmo: spec.MagazineSize, ReserveAmmo: spec.MaxReserveAmmo}
	p.Loadout.ActiveSlot = vo.SlotPrimary
}

func (s *RoomSimulator) botInput(p *entity.Player, tick uint64) entity.PlayerInput {
	r := s.room
	input := entity.PlayerInput{Seq: uint32(tick), ClientTick: tick, AimAngle: p.AimAngle, AimPitch: p.AimPitch}
	if r.Rules.Mode == "training" {
		// One target strafes in an unobstructed lane; targets never fire.
		if p.ID[len(p.ID)-1]%2 == 0 {
			input.MoveY = math.Sin(float64(tick)/100) * 0.35
		}
		return input
	}
	brain := s.brains[p.ID]
	if brain == nil {
		brain = &botBrain{}
		s.brains[p.ID] = brain
	}
	var enemy *entity.Player
	distance := math.Inf(1)
	ids := make([]string, 0, len(r.Players))
	for id := range r.Players {
		ids = append(ids, id)
	}
	sort.Strings(ids)
	for _, id := range ids {
		other := r.Players[id]
		if !other.IsAlive || other.Team == p.Team {
			continue
		}
		d := other.Pos.Sub(p.Pos).Length()
		if d < distance && HasLineOfSight(p.Pos, other.Pos, r) {
			enemy = other
			distance = d
		}
	}
	if enemy != nil {
		if brain.target != enemy.ID {
			brain.target = enemy.ID
			brain.seenAt = tick
		}
		input.AimPitch = math.Atan2(enemy.Pos.Z-p.Pos.Z, math.Hypot(enemy.Pos.X-p.Pos.X, enemy.Pos.Y-p.Pos.Y))
		desired := math.Atan2(enemy.Pos.Y-p.Pos.Y, enemy.Pos.X-p.Pos.X)
		diff := math.Atan2(math.Sin(desired-p.AimAngle), math.Cos(desired-p.AimAngle))
		input.AimAngle = p.AimAngle + math.Max(-0.09, math.Min(0.09, diff))
		input.IsFiring = tick-brain.seenAt >= 20 && math.Abs(diff) < 0.08
		if distance > 400 {
			delta := enemy.Pos.Sub(p.Pos).Normalize()
			input.MoveX = delta.X
			input.MoveY = delta.Y
			input.MoveZ = delta.Z
		}
		input.IsWalking = true
	} else {
		brain.target = ""
		if tick >= brain.nextPlan || len(brain.path) == 0 {
			// Search the opposing spawn, then patrol map quadrants; never chase an unseen player's position.
			goals := r.Map.TSpawns
			if p.Team == entity.TeamTerrorist {
				goals = r.Map.CTSpawns
			}
			goal := goals[int(tick/512)%len(goals)]
			if tick/512%3 == 2 {
				goal = vo.Vec3{X: r.Map.Width * 0.5, Y: r.Map.Height * 0.8}
			}
			brain.path = findPath(p.Pos, goal, r)
			brain.nextPlan = tick + 128
		}
		for len(brain.path) > 0 && brain.path[0].Sub(p.Pos).Length() < 18 {
			brain.path = brain.path[1:]
		}
		if len(brain.path) > 0 {
			delta := brain.path[0].Sub(p.Pos).Normalize()
			input.MoveX = delta.X
			input.MoveY = delta.Y
			input.MoveZ = delta.Z
			input.AimAngle = math.Atan2(delta.Y, delta.X)
		}
	}
	if p.Loadout.ActiveWeapon().ClipAmmo == 0 {
		input.IsReloading = true
		input.IsFiring = false
	}
	return input
}

// Breadth-first grid navigation with radius-inflated wall clearance.
func findPath(from, to vo.Vec3, r *entity.Room) []vo.Vec3 {
	const cell = 32.0
	cols, rows := int(r.Map.Width/cell), int(r.Map.Height/cell)
	index := func(v vo.Vec3) int {
		return min(rows-1, max(0, int(v.Y/cell)))*cols + min(cols-1, max(0, int(v.X/cell)))
	}
	start, goal := index(from), index(to)
	prev := make([]int, cols*rows)
	for i := range prev {
		prev[i] = -2
	}
	prev[start] = -1
	queue := []int{start}
	point := func(i int) vo.Vec3 {
		return vo.Vec3{X: (float64(i%cols) + 0.5) * cell, Y: (float64(i/cols) + 0.5) * cell, Z: from.Z}
	}
	for head := 0; head < len(queue); head++ {
		cur := queue[head]
		if cur == goal {
			break
		}
		x, y := cur%cols, cur/cols
		for _, d := range [][2]int{{1, 0}, {-1, 0}, {0, 1}, {0, -1}} {
			nx, ny := x+d[0], y+d[1]
			if nx < 0 || ny < 0 || nx >= cols || ny >= rows {
				continue
			}
			next := ny*cols + nx
			if prev[next] != -2 {
				continue
			}
			p := point(next)
			blocked := false
			r.Map.QueryWallsInBounds(p.X-16, p.Y-16, p.X+16, p.Y+16, func(w entity.Wall) bool {
				if p.X+16 > w.MinX && p.X-16 < w.MaxX && p.Y+16 > w.MinY && p.Y-16 < w.MaxY && p.Z+16 > w.MinZ && p.Z-16 < w.MaxZ {
					blocked = true
					return false
				}
				return true
			})
			if blocked {
				continue
			}
			prev[next] = cur
			queue = append(queue, next)
		}
	}
	if prev[goal] == -2 {
		return nil
	}
	var path []vo.Vec3
	for n := goal; n != start && n >= 0; n = prev[n] {
		path = append(path, point(n))
	}
	for i, j := 0, len(path)-1; i < j; i, j = i+1, j-1 {
		path[i], path[j] = path[j], path[i]
	}
	return path
}
