package engine

import (
	"context"
	"math"
	"time"

	"app/game/domain/entity"
	"app/game/domain/valueobject"
)

type TickResult struct {
	Tick       uint64
	Traces     []TraceSegment
	Hits       []HitEvent
	Explosions []ExplosionEvent
	RoundEvent *RoundEndEvent
}

type ExplosionEvent struct {
	Type   valueobject.WeaponID
	Pos    valueobject.Vec3
	Radius float64
}

type RoundEndEvent struct {
	WinnerTeam entity.Team
	Reason     string
	TScore     int
	CTScore    int
}

type RoomSimulator struct {
	room        *entity.Room
	inputBuffer map[string]entity.PlayerInput
	brains      map[string]*botBrain
	onTick      func(room *entity.Room, res TickResult)
}

func NewRoomSimulator(room *entity.Room, onTick func(room *entity.Room, res TickResult)) *RoomSimulator {
	return &RoomSimulator{
		room:        room,
		inputBuffer: make(map[string]entity.PlayerInput, room.Rules.MaxPlayers),
		brains:      make(map[string]*botBrain),
		onTick:      onTick,
	}
}

func (s *RoomSimulator) EnqueueInput(playerID string, input entity.PlayerInput) {
	s.room.Mu.Lock()
	defer s.room.Mu.Unlock()

	// Keep latest sequence number only (protect against out-of-order packets)
	if existing, ok := s.inputBuffer[playerID]; ok && input.Seq <= existing.Seq {
		return
	}
	s.inputBuffer[playerID] = input
}

func (s *RoomSimulator) Run(ctx context.Context) {
	tickInterval := time.Second / entity.TickRate // 15.625ms
	ticker := time.NewTicker(tickInterval)
	defer ticker.Stop()

	for {
		select {
		case <-ctx.Done():
			return
		case <-ticker.C:
			res := s.Step()
			if s.onTick != nil {
				s.onTick(s.room, res)
			}
		}
	}
}

func (s *RoomSimulator) Step() TickResult {
	s.room.Mu.Lock()
	defer s.room.Mu.Unlock()

	s.room.CurrentTick++
	tick := s.room.CurrentTick
	res := TickResult{Tick: tick}
	s.synchronizeBots()

	// 1. Update Match & Round Phase State Machine
	if roundEvt := s.updatePhaseStateMachine(tick); roundEvt != nil {
		res.RoundEvent = roundEvt
	}

	// 2. Process Player Inputs, Reloads, Movement, and Combat
	for id, player := range s.room.Players {
		if !player.IsAlive {
			if s.room.Rules.Mode == "training" || s.room.Phase == entity.PhaseWarmup {
				if player.RespawnTick == 0 {
					player.RespawnTick = tick + 2*entity.TickRate
				}
				if tick >= player.RespawnTick {
					pos := player.SpawnPos
					player.ResetForNewRound(pos, true)
					if player.IsBot && s.room.Rules.Mode != "training" {
						armBot(player)
					}
				}
			}
			player.RecordSnapshot(tick)
			continue
		}

		// Complete pending reload if target tick reached
		if player.ReloadFinishTick > 0 && tick >= player.ReloadFinishTick {
			s.finishReload(player)
		}

		if player.IsBot {
			s.inputBuffer[id] = s.botInput(player, tick)
		}
		if s.room.Rules.Mode == "training" {
			player.Money = entity.MaxPlayerMoney
			spec, _ := valueobject.GetWeaponSpec(player.Loadout.ActiveWeapon().ID)
			player.Loadout.ActiveWeapon().ReserveAmmo = spec.MaxReserveAmmo
		}
		input, hasInput := s.inputBuffer[id]
		if hasInput {
			s.handleWeaponSwitch(player, input.SwitchToSlot)
			StepPlayerMovement(player, input, s.room, entity.TickDurationSecs)

			if input.IsReloading {
				StartReload(player, tick)
			}

			if input.IsFiring && s.room.Phase != entity.PhaseFreezeTime && s.room.Phase != entity.PhaseRoundEnd && s.room.Phase != entity.PhaseMatchOver {
				wep := player.Loadout.ActiveWeapon()
				spec, ok := valueobject.GetWeaponSpec(wep.ID)
				if ok {
					if spec.IsUtility() {
						s.throwGrenade(player, spec)
					} else if spec.IsAutomatic || !player.TriggerHeld {
						traces, hits := FireWeapon(player, input.ClientTick, s.room)
						res.Traces = append(res.Traces, traces...)
						res.Hits = append(res.Hits, hits...)
					}
				}
			}
			player.TriggerHeld = input.IsFiring
			// Clear one-shot flags after processing
			input.IsReloading = false
			input.SwitchToSlot = 0
			s.inputBuffer[id] = input
		} else {
			// Apply friction even when no new packet arrived this tick
			StepPlayerMovement(player, entity.PlayerInput{Seq: player.LastProcessedSeq, AimAngle: player.AimAngle, AimPitch: player.AimPitch}, s.room, entity.TickDurationSecs)
		}

		// Record historical position for Lag Compensation
		player.RecordSnapshot(tick)
	}

	// 3. Step Active Grenades & Smoke Clouds
	res.Explosions = s.stepGrenades(tick, entity.TickDurationSecs)
	s.stepSmokes(tick)

	// 4. Evaluate Round Win Conditions during Live Phase
	if s.room.Rules.Mode != "training" && s.room.Phase == entity.PhaseLive && res.RoundEvent == nil {
		if evt := s.checkWinConditions(tick); evt != nil {
			res.RoundEvent = evt
		}
	}

	return res
}

func (s *RoomSimulator) handleWeaponSwitch(p *entity.Player, targetSlot valueobject.ItemSlot) {
	if targetSlot == 0 || targetSlot == p.Loadout.ActiveSlot {
		return
	}
	switch targetSlot {
	case valueobject.SlotPrimary:
		if p.Loadout.Primary.ID == valueobject.WeaponNone {
			return
		}
	case valueobject.SlotSecondary:
		if p.Loadout.Secondary.ID == valueobject.WeaponNone {
			return
		}
	case valueobject.SlotGrenade:
		if p.Loadout.HECount == 0 && p.Loadout.FlashCount == 0 && p.Loadout.SmokeCount == 0 {
			return
		}
	case valueobject.SlotC4:
		if !p.Loadout.HasC4 {
			return
		}
	}
	p.Loadout.ActiveSlot = targetSlot
	p.ReloadFinishTick = 0 // Cancel reload on weapon switch (CS 1.6 mechanic)
}

func (s *RoomSimulator) finishReload(p *entity.Player) {
	p.ReloadFinishTick = 0
	wep := p.Loadout.ActiveWeapon()
	spec, ok := valueobject.GetWeaponSpec(wep.ID)
	if !ok || !spec.IsFirearm() {
		return
	}
	needed := spec.MagazineSize - wep.ClipAmmo
	if needed == 0 || wep.ReserveAmmo == 0 {
		return
	}
	transfer := uint16(needed)
	if wep.ReserveAmmo < transfer {
		transfer = wep.ReserveAmmo
	}
	wep.ClipAmmo += uint8(transfer)
	wep.ReserveAmmo -= transfer
}

func (s *RoomSimulator) throwGrenade(p *entity.Player, spec valueobject.WeaponSpecification) {
	if s.room.CurrentTick < p.NextAttackTick {
		return
	}

	switch spec.ID {
	case valueobject.WeaponHEGrenade:
		if p.Loadout.HECount == 0 {
			return
		}
		p.Loadout.HECount--
	case valueobject.WeaponFlashbang:
		if p.Loadout.FlashCount == 0 {
			return
		}
		p.Loadout.FlashCount--
	case valueobject.WeaponSmokeGrenade:
		if p.Loadout.SmokeCount == 0 {
			return
		}
		p.Loadout.SmokeCount--
	default:
		return
	}

	p.NextAttackTick = s.room.CurrentTick + uint64(spec.CycleTicks)
	dir := valueobject.Direction(p.AimAngle, p.AimPitch)
	throwVel := dir.Scale(550.0).Add(p.Vel.Scale(0.35))

	s.room.ActiveGrenades = append(s.room.ActiveGrenades, entity.ActiveGrenade{
		ID:           s.room.NextEntityID(),
		Type:         spec.ID,
		OwnerID:      p.ID,
		Pos:          p.Pos.Add(dir.Scale(entity.PlayerRadius + 4)),
		Vel:          throwVel,
		DetonateTick: s.room.CurrentTick + (2 * entity.TickRate), // 2 seconds fuse
	})

	// Switch back to primary or secondary automatically after throwing
	if p.Loadout.HECount == 0 && p.Loadout.FlashCount == 0 && p.Loadout.SmokeCount == 0 {
		if p.Loadout.Primary.ID != valueobject.WeaponNone {
			p.Loadout.ActiveSlot = valueobject.SlotPrimary
		} else {
			p.Loadout.ActiveSlot = valueobject.SlotSecondary
		}
	}
}

func (s *RoomSimulator) stepGrenades(tick uint64, dt float64) []ExplosionEvent {
	if len(s.room.ActiveGrenades) == 0 {
		return nil
	}

	var explosions []ExplosionEvent
	remaining := s.room.ActiveGrenades[:0]

	for _, g := range s.room.ActiveGrenades {
		// Apply drag/friction to thrown grenade
		g.Vel = g.Vel.Scale(math.Pow(0.25, dt))
		nextPos := g.Pos.Add(g.Vel.Scale(dt))

		// Bounce off walls
		s.room.Map.QueryWallsInBounds(nextPos.X-8, nextPos.Y-8, nextPos.X+8, nextPos.Y+8, func(w entity.Wall) bool {
			if nextPos.X >= w.MinX && nextPos.X <= w.MaxX && nextPos.Y >= w.MinY && nextPos.Y <= w.MaxY && nextPos.Z >= w.MinZ && nextPos.Z <= w.MaxZ {
				// Simple reflection along velocity axis
				if g.Pos.X < w.MinX || g.Pos.X > w.MaxX {
					g.Vel.X = -g.Vel.X * 0.6
				}
				if g.Pos.Z < w.MinZ || g.Pos.Z > w.MaxZ {
					g.Vel.Z = -g.Vel.Z * 0.6
				}
				if g.Pos.Y < w.MinY || g.Pos.Y > w.MaxY {
					g.Vel.Y = -g.Vel.Y * 0.6
				}
				nextPos = g.Pos
				return false
			}
			return true
		})
		g.Pos = nextPos

		if tick >= g.DetonateTick {
			spec, _ := valueobject.GetWeaponSpec(g.Type)
			explosions = append(explosions, ExplosionEvent{
				Type:   g.Type,
				Pos:    g.Pos,
				Radius: spec.MaxRange,
			})

			switch g.Type {
			case valueobject.WeaponHEGrenade:
				s.applyHEDamage(g, spec)
			case valueobject.WeaponSmokeGrenade:
				s.room.ActiveSmokes = append(s.room.ActiveSmokes, entity.ActiveSmoke{
					ID:          s.room.NextEntityID(),
					Pos:         g.Pos,
					Radius:      spec.MaxRange,
					ExpiresTick: tick + (18 * entity.TickRate), // 18 seconds smoke duration
				})
			}
			continue
		}
		remaining = append(remaining, g)
	}
	s.room.ActiveGrenades = remaining
	return explosions
}

func (s *RoomSimulator) applyHEDamage(g entity.ActiveGrenade, spec valueobject.WeaponSpecification) {
	for _, p := range s.room.Players {
		if !p.IsAlive {
			continue
		}
		dist := p.Pos.DistanceTo(g.Pos)
		if dist > spec.MaxRange {
			continue
		}
		// Linear falloff from blast center
		falloff := 1.0 - (dist / spec.MaxRange)
		scaledSpec := spec
		scaledSpec.Damage = spec.Damage * falloff
		p.ApplyDamage(scaledSpec, 0)
	}
}

func (s *RoomSimulator) stepSmokes(tick uint64) {
	if len(s.room.ActiveSmokes) == 0 {
		return
	}
	active := s.room.ActiveSmokes[:0]
	for _, sm := range s.room.ActiveSmokes {
		if tick < sm.ExpiresTick {
			active = append(active, sm)
		}
	}
	s.room.ActiveSmokes = active
}

func (s *RoomSimulator) updatePhaseStateMachine(tick uint64) *RoundEndEvent {
	if s.room.Rules.Mode == "training" {
		return nil
	}
	if tick < s.room.PhaseEndTick {
		return nil
	}

	switch s.room.Phase {
	case entity.PhaseWarmup, entity.PhaseRoundEnd:
		if s.room.RoundNumber >= s.room.Rules.MaxRounds {
			s.room.Phase = entity.PhaseMatchOver
			return nil
		}
		s.startNewRound(tick)
	case entity.PhaseFreezeTime:
		s.room.Phase = entity.PhaseLive
		s.room.PhaseStartTick = tick
		s.room.PhaseEndTick = tick + s.room.Rules.RoundTicks
	case entity.PhaseLive:
		// Round timer expired: Counter-Terrorists win by default if C4 is not planted
		if !s.room.C4.IsPlanted {
			return s.endRound(tick, entity.TeamCounterTerrorist, "Target has been saved")
		}
	}
	return nil
}

func (s *RoomSimulator) startNewRound(tick uint64) {
	s.room.RoundNumber++
	s.room.Phase = entity.PhaseFreezeTime
	s.room.PhaseStartTick = tick
	s.room.PhaseEndTick = tick + s.room.Rules.FreezeTicks
	s.room.ActiveGrenades = s.room.ActiveGrenades[:0]
	s.room.ActiveSmokes = s.room.ActiveSmokes[:0]
	s.room.C4 = entity.PlantedC4{}

	tIdx, ctIdx := 0, 0
	for _, p := range s.room.Players {
		if p.Team == entity.TeamTerrorist {
			spawn := s.room.Map.TSpawns[tIdx%max(1, len(s.room.Map.TSpawns))]
			tIdx++
			p.ResetForNewRound(spawn, s.room.RoundNumber == 1)
			if p.IsBot {
				armBot(p)
			}
		} else if p.Team == entity.TeamCounterTerrorist {
			spawn := s.room.Map.CTSpawns[ctIdx%max(1, len(s.room.Map.CTSpawns))]
			ctIdx++
			p.ResetForNewRound(spawn, s.room.RoundNumber == 1)
			if p.IsBot {
				armBot(p)
			}
		}
	}
}

func (s *RoomSimulator) checkWinConditions(tick uint64) *RoundEndEvent {
	tCount, ctCount := s.room.TeamCounts()
	if tCount == 0 || ctCount == 0 {
		return nil // Don't end rounds when testing solo or waiting for players
	}

	tAlive, ctAlive := 0, 0
	for _, p := range s.room.Players {
		if !p.IsAlive {
			continue
		}
		switch p.Team {
		case entity.TeamTerrorist:
			tAlive++
		case entity.TeamCounterTerrorist:
			ctAlive++
		}
	}

	if ctAlive == 0 {
		return s.endRound(tick, entity.TeamTerrorist, "Terrorists Win")
	}
	if tAlive == 0 && !s.room.C4.IsPlanted {
		return s.endRound(tick, entity.TeamCounterTerrorist, "Counter-Terrorists Win")
	}
	return nil
}

func (s *RoomSimulator) endRound(tick uint64, winner entity.Team, reason string) *RoundEndEvent {
	s.room.Phase = entity.PhaseRoundEnd
	s.room.PhaseStartTick = tick
	s.room.PhaseEndTick = tick + s.room.Rules.RoundEndTicks

	var winReward, loseReward int
	if winner == entity.TeamTerrorist {
		s.room.TScore++
		s.room.TLossStreak = 0
		s.room.CTLossStreak = min(4, s.room.CTLossStreak+1)
		winReward = 3250
		loseReward = 1400 + (s.room.CTLossStreak-1)*500
	} else {
		s.room.CTScore++
		s.room.CTLossStreak = 0
		s.room.TLossStreak = min(4, s.room.TLossStreak+1)
		winReward = 3250
		loseReward = 1400 + (s.room.TLossStreak-1)*500
	}

	for _, p := range s.room.Players {
		if p.Team == winner {
			p.Money = min(entity.MaxPlayerMoney, p.Money+winReward)
		} else if p.Team != entity.TeamSpectator {
			p.Money = min(entity.MaxPlayerMoney, p.Money+loseReward)
		}
	}

	return &RoundEndEvent{
		WinnerTeam: winner,
		Reason:     reason,
		TScore:     s.room.TScore,
		CTScore:    s.room.CTScore,
	}
}
