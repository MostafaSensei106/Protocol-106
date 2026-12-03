package entity

import (
	"errors"
	"sync"

	"app/game/domain/valueobject"
)

const (
	TickRate         = 64
	TickDurationSecs = 1.0 / float64(TickRate) // 0.015625s per tick
	C4TimerTicks     = 40 * TickRate           // 40 seconds
	DefuseTicksNoKit = 10 * TickRate           // 10 seconds
	DefuseTicksKit   = 5 * TickRate            // 5 seconds with defuse kit
	PlantTicks       = 3 * TickRate            // 3 seconds to plant
)

var (
	ErrRoomFull          = errors.New("room is full")
	ErrPlayerNotFound    = errors.New("player not found")
	ErrInsufficientFunds = errors.New("insufficient funds")
	ErrOutsideBuyZone    = errors.New("player is outside buy zone")
	ErrBuyTimeExpired    = errors.New("buy time has expired")
	ErrTeamNotAllowed    = errors.New("weapon not allowed for player team")
)

type MatchPhase uint8

const (
	PhaseWarmup MatchPhase = iota
	PhaseFreezeTime
	PhaseLive
	PhaseRoundEnd
	PhaseMatchOver
)

type RoomRules struct {
	Mode          string
	FillBots      bool
	MaxPlayers    int
	MaxRounds     int // e.g., 16 (MR15) or 24 (MR12)
	WarmupTicks   uint64
	FreezeTicks   uint64
	RoundTicks    uint64
	RoundEndTicks uint64
	BuyTimeTicks  uint64
	FriendlyFire  bool
	InfiniteMoney bool
	KnivesOnly    bool
	AWPOnly       bool
}

func DefaultCompetitiveRules() RoomRules {
	return RoomRules{
		MaxPlayers:    4,
		Mode:          "competitive",
		FillBots:      true,
		MaxRounds:     24, // First to 13 wins (MR12)
		WarmupTicks:   30 * TickRate,
		FreezeTicks:   5 * TickRate,
		RoundTicks:    115 * TickRate,
		RoundEndTicks: 5 * TickRate,
		BuyTimeTicks:  20 * TickRate,
		FriendlyFire:  false,
	}
}

type ActiveGrenade struct {
	ID           uint32
	Type         valueobject.WeaponID // HE, Flashbang, Smoke
	OwnerID      string
	Pos          valueobject.Vec3
	Vel          valueobject.Vec3
	DetonateTick uint64
}

type ActiveSmoke struct {
	ID          uint32
	Pos         valueobject.Vec3
	Radius      float64
	ExpiresTick uint64
}

type PlantedC4 struct {
	IsPlanted        bool
	Pos              valueobject.Vec3
	ExplodeTick      uint64
	PlanterID        string
	DefuserID        string
	DefuseFinishTick uint64
}

type Room struct {
	Mu             sync.RWMutex
	ID             string
	Name           string
	HostID         string
	Map            *GameMap
	Rules          RoomRules
	CurrentTick    uint64
	Phase          MatchPhase
	PhaseStartTick uint64
	PhaseEndTick   uint64
	RoundNumber    int
	TScore         int
	CTScore        int
	TLossStreak    int
	CTLossStreak   int
	Players        map[string]*Player
	ActiveGrenades []ActiveGrenade
	ActiveSmokes   []ActiveSmoke
	C4             PlantedC4
	nextEntityID   uint32
}

func NewRoom(id, name, hostID string, gameMap *GameMap, rules RoomRules) *Room {
	return &Room{
		ID:             id,
		Name:           name,
		HostID:         hostID,
		Map:            gameMap,
		Rules:          rules,
		Phase:          PhaseWarmup,
		PhaseEndTick:   rules.WarmupTicks,
		Players:        make(map[string]*Player, rules.MaxPlayers),
		ActiveGrenades: make([]ActiveGrenade, 0, 16),
		ActiveSmokes:   make([]ActiveSmoke, 0, 8),
	}
}

func (r *Room) NextEntityID() uint32 {
	r.nextEntityID++
	return r.nextEntityID
}

func (r *Room) AddPlayer(id, name string, preferredTeam Team) (*Player, error) {
	// Count humans separately: a joining human replaces a bot on its assigned team.
	humans, tHumans, ctHumans := 0, 0, 0
	for _, p := range r.Players {
		if !p.IsBot {
			humans++
			switch p.Team {
			case TeamTerrorist:
				tHumans++
			case TeamCounterTerrorist:
				ctHumans++
			}
		}
	}
	if humans >= r.Rules.MaxPlayers {
		return nil, ErrRoomFull
	}
	team := preferredTeam
	if r.Rules.Mode == "training" {
		team = TeamTerrorist
	} else if team == TeamSpectator {
		if tHumans <= ctHumans {
			team = TeamTerrorist
		} else {
			team = TeamCounterTerrorist
		}
	}
	for botID, bot := range r.Players {
		if bot.IsBot && bot.Team == team && r.Rules.Mode != "training" {
			delete(r.Players, botID)
			break
		}
	}

	spawnPos := r.pickSpawnPoint(team)
	player := NewPlayer(id, name, team, spawnPos)
	if r.Rules.InfiniteMoney {
		player.Money = MaxPlayerMoney
	}
	r.Players[id] = player
	return player, nil
}

func (r *Room) TeamCounts() (tCount, ctCount int) {
	for _, p := range r.Players {
		switch p.Team {
		case TeamTerrorist:
			tCount++
		case TeamCounterTerrorist:
			ctCount++
		}
	}
	return tCount, ctCount
}

func (r *Room) pickSpawnPoint(team Team) valueobject.Vec3 {
	tCount, ctCount := r.TeamCounts()
	if team == TeamTerrorist && len(r.Map.TSpawns) > 0 {
		return r.Map.TSpawns[tCount%len(r.Map.TSpawns)]
	}
	if team == TeamCounterTerrorist && len(r.Map.CTSpawns) > 0 {
		return r.Map.CTSpawns[ctCount%len(r.Map.CTSpawns)]
	}
	return valueobject.Vec3{X: r.Map.Width / 2, Y: r.Map.Height / 2}
}

func (r *Room) BuyWeapon(playerID string, weaponID valueobject.WeaponID) error {
	player, exists := r.Players[playerID]
	if !exists {
		return ErrPlayerNotFound
	}
	if !player.IsAlive {
		return errors.New("dead players cannot buy")
	}

	// Check buy time
	if r.Rules.Mode != "training" && r.Phase != PhaseWarmup && r.Phase != PhaseFreezeTime {
		if r.Phase != PhaseLive || (r.CurrentTick-r.PhaseStartTick) > r.Rules.BuyTimeTicks {
			return ErrBuyTimeExpired
		}
	}

	// Check buy zone
	inBuyZone := false
	switch player.Team {
	case TeamTerrorist:
		inBuyZone = r.Map.BuyZoneT.Contains(player.Pos)
	case TeamCounterTerrorist:
		inBuyZone = r.Map.BuyZoneCT.Contains(player.Pos)
	}
	if !inBuyZone && r.Phase != PhaseWarmup && r.Rules.Mode != "training" {
		return ErrOutsideBuyZone
	}

	spec, ok := valueobject.GetWeaponSpec(weaponID)
	if !ok {
		return errors.New("invalid weapon id")
	}

	// Team restriction check
	if spec.TeamAllowed == valueobject.TeamTOnly && player.Team != TeamTerrorist {
		return ErrTeamNotAllowed
	}
	if spec.TeamAllowed == valueobject.TeamCTOnly && player.Team != TeamCounterTerrorist {
		return ErrTeamNotAllowed
	}

	// Economy check
	if !r.Rules.InfiniteMoney && player.Money < spec.Price {
		return ErrInsufficientFunds
	}

	switch spec.Slot {
	case valueobject.SlotPrimary:
		player.Loadout.Primary = &WeaponInstance{
			ID:          spec.ID,
			ClipAmmo:    spec.MagazineSize,
			ReserveAmmo: spec.MaxReserveAmmo,
		}
		player.Loadout.ActiveSlot = valueobject.SlotPrimary
	case valueobject.SlotSecondary:
		player.Loadout.Secondary = &WeaponInstance{
			ID:          spec.ID,
			ClipAmmo:    spec.MagazineSize,
			ReserveAmmo: spec.MaxReserveAmmo,
		}
		player.Loadout.ActiveSlot = valueobject.SlotSecondary
	case valueobject.SlotGrenade:
		switch spec.ID {
		case valueobject.WeaponHEGrenade:
			if player.Loadout.HECount >= 1 {
				return errors.New("already carrying max HE grenades")
			}
			player.Loadout.HECount++
		case valueobject.WeaponFlashbang:
			if player.Loadout.FlashCount >= 2 {
				return errors.New("already carrying max flashbangs")
			}
			player.Loadout.FlashCount++
		case valueobject.WeaponSmokeGrenade:
			if player.Loadout.SmokeCount >= 1 {
				return errors.New("already carrying max smoke grenades")
			}
			player.Loadout.SmokeCount++
		}
	default:
		return errors.New("item cannot be bought directly")
	}

	if !r.Rules.InfiniteMoney {
		player.Money -= spec.Price
	}
	player.ReloadFinishTick = 0
	return nil
}
