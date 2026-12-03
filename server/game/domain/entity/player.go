package entity

import "app/game/domain/valueobject"

type Team uint8

const (
	TeamSpectator Team = iota
	TeamTerrorist
	TeamCounterTerrorist
)

const (
	PlayerRadius       = 16.0
	WalkSpeedFactor    = 0.52
	MaxPlayerMoney     = 16000
	LagHistoryCapacity = 64
)

type WeaponInstance struct {
	ID          valueobject.WeaponID
	ClipAmmo    uint8
	ReserveAmmo uint16
}

type PlayerLoadout struct {
	Primary      *WeaponInstance
	Secondary    *WeaponInstance
	Melee        *WeaponInstance
	HECount      uint8
	FlashCount   uint8
	SmokeCount   uint8
	HasC4        bool
	HasDefuseKit bool
	ActiveSlot   valueobject.ItemSlot
}

func (l *PlayerLoadout) ActiveWeapon() *WeaponInstance {
	switch l.ActiveSlot {
	case valueobject.SlotPrimary:
		if l.Primary.ID != valueobject.WeaponNone {
			return l.Primary
		}
	case valueobject.SlotSecondary:
		if l.Secondary.ID != valueobject.WeaponNone {
			return l.Secondary
		}
	case valueobject.SlotMelee:
		return l.Melee
	case valueobject.SlotGrenade:
		if l.HECount > 0 {
			return &WeaponInstance{ID: valueobject.WeaponHEGrenade, ClipAmmo: l.HECount}
		}
		if l.FlashCount > 0 {
			return &WeaponInstance{ID: valueobject.WeaponFlashbang, ClipAmmo: l.FlashCount}
		}
		if l.SmokeCount > 0 {
			return &WeaponInstance{ID: valueobject.WeaponSmokeGrenade, ClipAmmo: l.SmokeCount}
		}
	case valueobject.SlotC4:
		if l.HasC4 {
			return &WeaponInstance{ID: valueobject.WeaponC4, ClipAmmo: 1}
		}
	}
	return l.Melee
}

type PositionSnapshot struct {
	Tick    uint64
	Pos     valueobject.Vec3
	IsAlive bool
}

type PlayerInput struct {
	Seq          uint32
	ClientTick   uint64
	MoveX        float64
	MoveY        float64
	MoveZ        float64
	AimPitch     float64
	AimAngle     float64
	IsWalking    bool
	IsFiring     bool
	IsReloading  bool
	SwitchToSlot valueobject.ItemSlot
}

type Player struct {
	IsBot            bool
	TriggerHeld      bool
	RespawnTick      uint64
	SpawnPos         valueobject.Vec3
	ID               string
	Name             string
	Team             Team
	Pos              valueobject.Vec3
	Vel              valueobject.Vec3
	AimAngle         float64
	AimPitch         float64
	HP               int
	Armor            int
	HasHelmet        bool
	Money            int
	IsAlive          bool
	IsWalking        bool
	Loadout          PlayerLoadout
	NextAttackTick   uint64 // Server tick when weapon can fire again
	ReloadFinishTick uint64 // 0 if not reloading, >0 target tick
	ConsecutiveShots uint8  // Tracks spray/recoil buildup
	LastShotTick     uint64
	LastProcessedSeq uint32
	Kills            int
	Deaths           int

	// Fixed-size Ring Buffer for Zero-Allocation Lag Compensation
	history     [LagHistoryCapacity]PositionSnapshot
	historyHead int
}

func NewPlayer(id, name string, team Team, spawnPos valueobject.Vec3) *Player {
	p := &Player{
		ID:      id,
		Name:    name,
		Team:    team,
		Pos:     spawnPos,
		HP:      100,
		Money:   800,
		IsAlive: team != TeamSpectator,
	}
	p.ResetForNewRound(spawnPos, true)
	return p
}

func (p *Player) ResetForNewRound(spawnPos valueobject.Vec3, fullReset bool) {
	wasDead := !p.IsAlive
	p.TriggerHeld = false
	p.RespawnTick = 0
	p.history = [LagHistoryCapacity]PositionSnapshot{}
	p.historyHead = 0
	p.SpawnPos = spawnPos
	p.Pos = spawnPos
	p.Vel = valueobject.Vec3{}
	p.HP = 100
	p.NextAttackTick = 0
	p.ReloadFinishTick = 0
	p.ConsecutiveShots = 0
	p.IsAlive = p.Team != TeamSpectator

	if fullReset || wasDead {
		p.Armor = 0
		p.HasHelmet = false
		p.Loadout = PlayerLoadout{
			Primary:    &WeaponInstance{},
			Secondary:  &WeaponInstance{},
			Melee:      &WeaponInstance{ID: valueobject.WeaponKnife},
			ActiveSlot: valueobject.SlotSecondary,
		}
		switch p.Team {
		case TeamTerrorist:
			spec, _ := valueobject.GetWeaponSpec(valueobject.WeaponGlock)
			p.Loadout.Secondary = &WeaponInstance{
				ID:          spec.ID,
				ClipAmmo:    spec.MagazineSize,
				ReserveAmmo: spec.MaxReserveAmmo,
			}
		case TeamCounterTerrorist:
			spec, _ := valueobject.GetWeaponSpec(valueobject.WeaponUSP)
			p.Loadout.Secondary = &WeaponInstance{
				ID:          spec.ID,
				ClipAmmo:    spec.MagazineSize,
				ReserveAmmo: spec.MaxReserveAmmo,
			}
		}
	}

	if p.Loadout.Primary.ID != valueobject.WeaponNone {
		p.Loadout.ActiveSlot = valueobject.SlotPrimary
	} else {
		p.Loadout.ActiveSlot = valueobject.SlotSecondary
	}
}

func (p *Player) RecordSnapshot(tick uint64) {
	p.history[p.historyHead] = PositionSnapshot{
		Tick:    tick,
		Pos:     p.Pos,
		IsAlive: p.IsAlive,
	}
	p.historyHead = (p.historyHead + 1) % LagHistoryCapacity
}

func (p *Player) GetPositionAtTick(targetTick uint64) (valueobject.Vec3, bool) {
	for i := 0; i < LagHistoryCapacity; i++ {
		idx := (p.historyHead - 1 - i + LagHistoryCapacity) % LagHistoryCapacity
		snap := p.history[idx]
		if snap.Tick == 0 {
			break
		}
		if snap.Tick == targetTick {
			return snap.Pos, snap.IsAlive
		}
	}
	return p.Pos, p.IsAlive
}

func (p *Player) ApplyDamage(spec valueobject.WeaponSpecification, distance float64) (died bool, actualDamage int) {
	if !p.IsAlive {
		return false, 0
	}
	hasArmor := p.Armor > 0
	dmg := spec.CalculateDamageAtDistance(distance, hasArmor)
	intDmg := int(dmg)
	if intDmg <= 0 {
		return false, 0
	}

	if hasArmor {
		unarmoredDmg := spec.CalculateDamageAtDistance(distance, false)
		armorReduction := int((unarmoredDmg - dmg) * 0.5)
		if armorReduction < 1 {
			armorReduction = 1
		}
		p.Armor -= armorReduction
		if p.Armor < 0 {
			p.Armor = 0
			p.HasHelmet = false
		}
	}

	p.HP -= intDmg
	if p.HP <= 0 {
		p.HP = 0
		p.IsAlive = false
		p.Deaths++
		return true, intDmg
	}

	return false, intDmg

}
