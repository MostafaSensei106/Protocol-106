package valueobject

import "fmt"

type ItemSlot uint8

const (
	SlotPrimary   ItemSlot = 1
	SlotSecondary ItemSlot = 2
	SlotMelee     ItemSlot = 3
	SlotGrenade   ItemSlot = 4
	SlotC4        ItemSlot = 5
)

type TeamRestriction uint8

const (
	TeamBoth TeamRestriction = iota
	TeamTOnly
	TeamCTOnly
)

type WeaponID uint8

const (
	WeaponNone WeaponID = iota
	// Melee
	WeaponKnife
	// Pistols (Slot 2)
	WeaponGlock
	WeaponUSP
	WeaponP228
	WeaponDeagle
	WeaponElite
	WeaponFiveSeven
	// Shotguns (Slot 1)
	WeaponM3
	WeaponXM1014
	// SMGs (Slot 1)
	WeaponMAC10
	WeaponTMP
	WeaponMP5
	WeaponUMP45
	WeaponP90
	// Rifles (Slot 1)
	WeaponGalil
	WeaponFamas
	WeaponAK47
	WeaponScout
	WeaponSG552
	WeaponM4A1
	WeaponAUG
	WeaponAWP
	WeaponG3SG1
	WeaponSG550
	// Heavy (Slot 1)
	WeaponM249
	// Utilities & Bomb (Slot 4 & 5)
	WeaponHEGrenade
	WeaponFlashbang
	WeaponSmokeGrenade
	WeaponC4

	maxWeaponID // Sentinel for array sizing and bounds checking
)

type WeaponSpecification struct {
	ID               WeaponID
	Name             string
	Slot             ItemSlot
	TeamAllowed      TeamRestriction
	Price            int
	KillReward       int
	MaxSpeed         float64 // Units/sec while holding weapon (Knife = 250, AWP = 210)
	Damage           float64 // Base damage at 0 distance
	ArmorRatio       float64 // CS 1.6 Armor Ratio (effective armor pen = ArmorRatio * 0.5)
	RangeModifier    float64 // Damage multiplier per 500 units (e.g., 0.98 for AK-47)
	MaxRange         float64 // Max trace distance in game units
	PenetrationPower uint8   // Number of surfaces/walls bullet can pierce
	PenetrationDepth float64 // Max thickness per surface
	CycleTicks       uint16  // Ticks between shots at 64Hz (1 tick = 15.625ms)
	ReloadTicks      uint16  // Ticks required to complete reload at 64Hz
	MagazineSize     uint8
	MaxReserveAmmo   uint16
	BulletsPerShot   uint8   // 1 for normal guns, 6-9 for shotguns
	BaseSpread       float64 // Standing inaccuracy (radians)
	MoveSpread       float64 // Running inaccuracy penalty (radians)
	RecoilPunch      float64 // Kickback intensity per consecutive shot
	IsAutomatic      bool
}

func (id WeaponID) IsValid() bool {
	return id > WeaponNone && id < maxWeaponID
}

func (w WeaponSpecification) IsFirearm() bool {
	return w.Slot == SlotPrimary || w.Slot == SlotSecondary
}

func (w WeaponSpecification) IsUtility() bool {
	return w.Slot == SlotGrenade
}

func (w WeaponSpecification) CalculateDamageAtDistance(distance float64, hasArmor bool) float64 {
	if distance > w.MaxRange {
		return 0
	}
	// GoldSrc falloff formula: Damage * (RangeModifier ^ (distance / 500))
	falloff := powApprox(w.RangeModifier, distance/500.0)
	dmg := w.Damage * falloff

	if hasArmor && w.ArmorRatio > 0 {
		// In CS 1.6, ArmorRatio is doubled internally for bullet penetration
		penetration := w.ArmorRatio * 0.5
		if penetration > 1.0 {
			penetration = 1.0
		}
		dmg *= penetration
	}
	return dmg
}

func powApprox(base, exp float64) float64 {
	if exp <= 0 || base == 1.0 {
		return 1.0
	}
	// Linearized fast approximation for small exponents (distance/500 is typically 0..4)
	res := 1.0
	intPart := int(exp)
	fracPart := exp - float64(intPart)
	for i := 0; i < intPart; i++ {
		res *= base
	}
	res *= 1.0 - (1.0-base)*fracPart
	return res
}

var weaponRegistry = [maxWeaponID]WeaponSpecification{
	WeaponKnife: {
		ID: WeaponKnife, Name: "Knife", Slot: SlotMelee, TeamAllowed: TeamBoth,
		Price: 0, KillReward: 1500, MaxSpeed: 250.0,
		Damage: 65.0, ArmorRatio: 1.70, RangeModifier: 1.0, MaxRange: 48.0,
		CycleTicks: 26, // ~400ms
	},
	WeaponGlock: {
		ID: WeaponGlock, Name: "Glock-18", Slot: SlotSecondary, TeamAllowed: TeamTOnly,
		Price: 400, KillReward: 300, MaxSpeed: 250.0,
		Damage: 25.0, ArmorRatio: 1.05, RangeModifier: 0.75, MaxRange: 4096.0,
		PenetrationPower: 1, PenetrationDepth: 12.0,
		CycleTicks: 10, ReloadTicks: 141, MagazineSize: 20, MaxReserveAmmo: 120,
		BulletsPerShot: 1, BaseSpread: 0.025, MoveSpread: 0.045, RecoilPunch: 0.015,
	},
	WeaponUSP: {
		ID: WeaponUSP, Name: "USP Tactical", Slot: SlotSecondary, TeamAllowed: TeamCTOnly,
		Price: 500, KillReward: 300, MaxSpeed: 250.0,
		Damage: 34.0, ArmorRatio: 1.00, RangeModifier: 0.79, MaxRange: 4096.0,
		PenetrationPower: 1, PenetrationDepth: 14.0,
		CycleTicks: 11, ReloadTicks: 173, MagazineSize: 12, MaxReserveAmmo: 100,
		BulletsPerShot: 1, BaseSpread: 0.018, MoveSpread: 0.040, RecoilPunch: 0.018,
	},
	WeaponP228: {
		ID: WeaponP228, Name: "P228", Slot: SlotSecondary, TeamAllowed: TeamBoth,
		Price: 600, KillReward: 300, MaxSpeed: 250.0,
		Damage: 32.0, ArmorRatio: 1.25, RangeModifier: 0.80, MaxRange: 4096.0,
		PenetrationPower: 1, PenetrationDepth: 14.0,
		CycleTicks: 10, ReloadTicks: 173, MagazineSize: 13, MaxReserveAmmo: 52,
		BulletsPerShot: 1, BaseSpread: 0.020, MoveSpread: 0.042, RecoilPunch: 0.017,
	},
	WeaponDeagle: {
		ID: WeaponDeagle, Name: "Desert Eagle", Slot: SlotSecondary, TeamAllowed: TeamBoth,
		Price: 650, KillReward: 300, MaxSpeed: 250.0,
		Damage: 54.0, ArmorRatio: 1.50, RangeModifier: 0.81, MaxRange: 4096.0,
		PenetrationPower: 2, PenetrationDepth: 32.0,
		CycleTicks: 15, ReloadTicks: 141, MagazineSize: 7, MaxReserveAmmo: 35,
		BulletsPerShot: 1, BaseSpread: 0.015, MoveSpread: 0.075, RecoilPunch: 0.045,
	},
	WeaponElite: {
		ID: WeaponElite, Name: "Dual Berettas", Slot: SlotSecondary, TeamAllowed: TeamTOnly,
		Price: 800, KillReward: 300, MaxSpeed: 250.0,
		Damage: 36.0, ArmorRatio: 1.05, RangeModifier: 0.75, MaxRange: 4096.0,
		PenetrationPower: 1, PenetrationDepth: 12.0,
		CycleTicks: 8, ReloadTicks: 243, MagazineSize: 30, MaxReserveAmmo: 120,
		BulletsPerShot: 1, BaseSpread: 0.028, MoveSpread: 0.050, RecoilPunch: 0.020,
	},
	WeaponFiveSeven: {
		ID: WeaponFiveSeven, Name: "Five-SeveN", Slot: SlotSecondary, TeamAllowed: TeamCTOnly,
		Price: 750, KillReward: 300, MaxSpeed: 250.0,
		Damage: 25.0, ArmorRatio: 1.50, RangeModifier: 0.885, MaxRange: 4096.0,
		PenetrationPower: 1, PenetrationDepth: 16.0,
		CycleTicks: 10, ReloadTicks: 198, MagazineSize: 20, MaxReserveAmmo: 100,
		BulletsPerShot: 1, BaseSpread: 0.019, MoveSpread: 0.040, RecoilPunch: 0.016,
	},
	WeaponM3: {
		ID: WeaponM3, Name: "Benelli M3", Slot: SlotPrimary, TeamAllowed: TeamBoth,
		Price: 1700, KillReward: 900, MaxSpeed: 230.0,
		Damage: 20.0, ArmorRatio: 1.00, RangeModifier: 0.70, MaxRange: 3000.0,
		PenetrationPower: 0, PenetrationDepth: 0.0,
		CycleTicks: 56, ReloadTicks: 160, MagazineSize: 8, MaxReserveAmmo: 32,
		BulletsPerShot: 9, BaseSpread: 0.095, MoveSpread: 0.030, RecoilPunch: 0.060,
	},
	WeaponXM1014: {
		ID: WeaponXM1014, Name: "Benelli XM1014", Slot: SlotPrimary, TeamAllowed: TeamBoth,
		Price: 3000, KillReward: 900, MaxSpeed: 240.0,
		Damage: 20.0, ArmorRatio: 1.00, RangeModifier: 0.70, MaxRange: 3000.0,
		PenetrationPower: 0, PenetrationDepth: 0.0,
		CycleTicks: 16, ReloadTicks: 160, MagazineSize: 7, MaxReserveAmmo: 32,
		BulletsPerShot: 6, BaseSpread: 0.090, MoveSpread: 0.035, RecoilPunch: 0.045,
		IsAutomatic: true,
	},
	WeaponMAC10: {
		ID: WeaponMAC10, Name: "INGRAM MAC-10", Slot: SlotPrimary, TeamAllowed: TeamTOnly,
		Price: 1400, KillReward: 600, MaxSpeed: 250.0,
		Damage: 29.0, ArmorRatio: 0.95, RangeModifier: 0.82, MaxRange: 4096.0,
		PenetrationPower: 1, PenetrationDepth: 12.0,
		CycleTicks: 5, ReloadTicks: 205, MagazineSize: 30, MaxReserveAmmo: 100,
		BulletsPerShot: 1, BaseSpread: 0.035, MoveSpread: 0.030, RecoilPunch: 0.022,
		IsAutomatic: true,
	},
	WeaponTMP: {
		ID: WeaponTMP, Name: "Steyr TMP", Slot: SlotPrimary, TeamAllowed: TeamCTOnly,
		Price: 1250, KillReward: 600, MaxSpeed: 250.0,
		Damage: 26.0, ArmorRatio: 0.85, RangeModifier: 0.84, MaxRange: 4096.0,
		PenetrationPower: 1, PenetrationDepth: 10.0,
		CycleTicks: 5, ReloadTicks: 134, MagazineSize: 30, MaxReserveAmmo: 120,
		BulletsPerShot: 1, BaseSpread: 0.030, MoveSpread: 0.025, RecoilPunch: 0.018,
		IsAutomatic: true,
	},
	WeaponMP5: {
		ID: WeaponMP5, Name: "H&K MP5-Navy", Slot: SlotPrimary, TeamAllowed: TeamBoth,
		Price: 1500, KillReward: 600, MaxSpeed: 250.0,
		Damage: 26.0, ArmorRatio: 1.00, RangeModifier: 0.84, MaxRange: 4096.0,
		PenetrationPower: 1, PenetrationDepth: 14.0,
		CycleTicks: 5, ReloadTicks: 166, MagazineSize: 30, MaxReserveAmmo: 120,
		BulletsPerShot: 1, BaseSpread: 0.024, MoveSpread: 0.028, RecoilPunch: 0.018,
		IsAutomatic: true,
	},
	WeaponUMP45: {
		ID: WeaponUMP45, Name: "H&K UMP45", Slot: SlotPrimary, TeamAllowed: TeamBoth,
		Price: 1700, KillReward: 600, MaxSpeed: 250.0,
		Damage: 30.0, ArmorRatio: 1.00, RangeModifier: 0.82, MaxRange: 4096.0,
		PenetrationPower: 1, PenetrationDepth: 15.0,
		CycleTicks: 7, ReloadTicks: 224, MagazineSize: 25, MaxReserveAmmo: 100,
		BulletsPerShot: 1, BaseSpread: 0.026, MoveSpread: 0.032, RecoilPunch: 0.022,
		IsAutomatic: true,
	},
	WeaponP90: {
		ID: WeaponP90, Name: "FN P90", Slot: SlotPrimary, TeamAllowed: TeamBoth,
		Price: 2350, KillReward: 600, MaxSpeed: 245.0,
		Damage: 21.0, ArmorRatio: 1.50, RangeModifier: 0.885, MaxRange: 4096.0,
		PenetrationPower: 1, PenetrationDepth: 16.0,
		CycleTicks: 4, ReloadTicks: 218, MagazineSize: 50, MaxReserveAmmo: 100,
		BulletsPerShot: 1, BaseSpread: 0.032, MoveSpread: 0.025, RecoilPunch: 0.016,
		IsAutomatic: true,
	},
	WeaponGalil: {
		ID: WeaponGalil, Name: "IMI Galil", Slot: SlotPrimary, TeamAllowed: TeamTOnly,
		Price: 2000, KillReward: 300, MaxSpeed: 240.0,
		Damage: 30.0, ArmorRatio: 1.55, RangeModifier: 0.98, MaxRange: 8192.0,
		PenetrationPower: 2, PenetrationDepth: 28.0,
		CycleTicks: 6, ReloadTicks: 166, MagazineSize: 35, MaxReserveAmmo: 90,
		BulletsPerShot: 1, BaseSpread: 0.018, MoveSpread: 0.110, RecoilPunch: 0.028,
		IsAutomatic: true,
	},
	WeaponFamas: {
		ID: WeaponFamas, Name: "FAMAS", Slot: SlotPrimary, TeamAllowed: TeamCTOnly,
		Price: 2250, KillReward: 300, MaxSpeed: 240.0,
		Damage: 30.0, ArmorRatio: 1.40, RangeModifier: 0.96, MaxRange: 8192.0,
		PenetrationPower: 2, PenetrationDepth: 26.0,
		CycleTicks: 6, ReloadTicks: 211, MagazineSize: 25, MaxReserveAmmo: 90,
		BulletsPerShot: 1, BaseSpread: 0.017, MoveSpread: 0.105, RecoilPunch: 0.026,
		IsAutomatic: true,
	},
	WeaponAK47: {
		ID: WeaponAK47, Name: "AK-47", Slot: SlotPrimary, TeamAllowed: TeamTOnly,
		Price: 2500, KillReward: 300, MaxSpeed: 221.0,
		Damage: 36.0, ArmorRatio: 1.55, RangeModifier: 0.98, MaxRange: 8192.0,
		PenetrationPower: 2, PenetrationDepth: 35.0,
		CycleTicks: 6, ReloadTicks: 160, MagazineSize: 30, MaxReserveAmmo: 90,
		BulletsPerShot: 1, BaseSpread: 0.014, MoveSpread: 0.140, RecoilPunch: 0.035,
		IsAutomatic: true,
	},
	WeaponScout: {
		ID: WeaponScout, Name: "Steyr Scout", Slot: SlotPrimary, TeamAllowed: TeamBoth,
		Price: 2750, KillReward: 300, MaxSpeed: 260.0, // Fastest weapon in CS 1.6!
		Damage: 75.0, ArmorRatio: 1.70, RangeModifier: 0.98, MaxRange: 8192.0,
		PenetrationPower: 3, PenetrationDepth: 55.0,
		CycleTicks: 80, ReloadTicks: 128, MagazineSize: 10, MaxReserveAmmo: 90,
		BulletsPerShot: 1, BaseSpread: 0.003, MoveSpread: 0.045, RecoilPunch: 0.050,
	},
	WeaponSG552: {
		ID: WeaponSG552, Name: "SIG SG-552", Slot: SlotPrimary, TeamAllowed: TeamTOnly,
		Price: 3500, KillReward: 300, MaxSpeed: 235.0,
		Damage: 33.0, ArmorRatio: 1.40, RangeModifier: 0.955, MaxRange: 8192.0,
		PenetrationPower: 2, PenetrationDepth: 32.0,
		CycleTicks: 6, ReloadTicks: 192, MagazineSize: 30, MaxReserveAmmo: 90,
		BulletsPerShot: 1, BaseSpread: 0.013, MoveSpread: 0.120, RecoilPunch: 0.030,
		IsAutomatic: true,
	},
	WeaponM4A1: {
		ID: WeaponM4A1, Name: "M4A1 Carbine", Slot: SlotPrimary, TeamAllowed: TeamCTOnly,
		Price: 3100, KillReward: 300, MaxSpeed: 230.0,
		Damage: 33.0, ArmorRatio: 1.40, RangeModifier: 0.97, MaxRange: 8192.0,
		PenetrationPower: 2, PenetrationDepth: 30.0,
		CycleTicks: 6, ReloadTicks: 198, MagazineSize: 30, MaxReserveAmmo: 90,
		BulletsPerShot: 1, BaseSpread: 0.012, MoveSpread: 0.115, RecoilPunch: 0.027,
		IsAutomatic: true,
	},
	WeaponAUG: {
		ID: WeaponAUG, Name: "Steyr AUG", Slot: SlotPrimary, TeamAllowed: TeamCTOnly,
		Price: 3500, KillReward: 300, MaxSpeed: 240.0,
		Damage: 32.0, ArmorRatio: 1.40, RangeModifier: 0.96, MaxRange: 8192.0,
		PenetrationPower: 2, PenetrationDepth: 32.0,
		CycleTicks: 6, ReloadTicks: 211, MagazineSize: 30, MaxReserveAmmo: 90,
		BulletsPerShot: 1, BaseSpread: 0.013, MoveSpread: 0.115, RecoilPunch: 0.028,
		IsAutomatic: true,
	},
	WeaponAWP: {
		ID: WeaponAWP, Name: "AWP Magnum", Slot: SlotPrimary, TeamAllowed: TeamBoth,
		Price: 4750, KillReward: 100, MaxSpeed: 210.0,
		Damage: 115.0, ArmorRatio: 1.95, RangeModifier: 0.99, MaxRange: 8192.0,
		PenetrationPower: 3, PenetrationDepth: 85.0,
		CycleTicks: 93, ReloadTicks: 230, MagazineSize: 10, MaxReserveAmmo: 30,
		BulletsPerShot: 1, BaseSpread: 0.002, MoveSpread: 0.250, RecoilPunch: 0.090,
	},
	WeaponG3SG1: {
		ID: WeaponG3SG1, Name: "H&K G3/SG-1", Slot: SlotPrimary, TeamAllowed: TeamTOnly,
		Price: 5000, KillReward: 300, MaxSpeed: 210.0,
		Damage: 80.0, ArmorRatio: 1.65, RangeModifier: 0.98, MaxRange: 8192.0,
		PenetrationPower: 3, PenetrationDepth: 65.0,
		CycleTicks: 16, ReloadTicks: 294, MagazineSize: 20, MaxReserveAmmo: 90,
		BulletsPerShot: 1, BaseSpread: 0.005, MoveSpread: 0.180, RecoilPunch: 0.055,
		IsAutomatic: true,
	},
	WeaponSG550: {
		ID: WeaponSG550, Name: "SIG SG-550", Slot: SlotPrimary, TeamAllowed: TeamCTOnly,
		Price: 4200, KillReward: 300, MaxSpeed: 210.0,
		Damage: 70.0, ArmorRatio: 1.45, RangeModifier: 0.98, MaxRange: 8192.0,
		PenetrationPower: 3, PenetrationDepth: 60.0,
		CycleTicks: 16, ReloadTicks: 218, MagazineSize: 30, MaxReserveAmmo: 90,
		BulletsPerShot: 1, BaseSpread: 0.005, MoveSpread: 0.175, RecoilPunch: 0.050,
		IsAutomatic: true,
	},
	WeaponM249: {
		ID: WeaponM249, Name: "FN M249 Para", Slot: SlotPrimary, TeamAllowed: TeamBoth,
		Price: 5750, KillReward: 300, MaxSpeed: 220.0,
		Damage: 32.0, ArmorRatio: 1.50, RangeModifier: 0.97, MaxRange: 8192.0,
		PenetrationPower: 2, PenetrationDepth: 35.0,
		CycleTicks: 6, ReloadTicks: 307, MagazineSize: 100, MaxReserveAmmo: 200,
		BulletsPerShot: 1, BaseSpread: 0.025, MoveSpread: 0.160, RecoilPunch: 0.032,
		IsAutomatic: true,
	},
	WeaponHEGrenade: {
		ID: WeaponHEGrenade, Name: "HE Grenade", Slot: SlotGrenade, TeamAllowed: TeamBoth,
		Price: 300, KillReward: 300, MaxSpeed: 250.0,
		Damage: 98.0, ArmorRatio: 1.20, MaxRange: 350.0, // Blast radius
		CycleTicks: 64, MagazineSize: 1,
	},
	WeaponFlashbang: {
		ID: WeaponFlashbang, Name: "Flashbang", Slot: SlotGrenade, TeamAllowed: TeamBoth,
		Price: 200, KillReward: 0, MaxSpeed: 250.0,
		MaxRange:   750.0, // Flash effective radius
		CycleTicks: 64, MagazineSize: 2,
	},
	WeaponSmokeGrenade: {
		ID: WeaponSmokeGrenade, Name: "Smoke Grenade", Slot: SlotGrenade, TeamAllowed: TeamBoth,
		Price: 300, KillReward: 0, MaxSpeed: 250.0,
		MaxRange:   180.0, // Smoke cloud radius
		CycleTicks: 64, MagazineSize: 1,
	},
	WeaponC4: {
		ID: WeaponC4, Name: "C4 Explosive", Slot: SlotC4, TeamAllowed: TeamTOnly,
		Price: 0, KillReward: 0, MaxSpeed: 250.0,
		MaxRange:     1750.0, // Explosion radius
		CycleTicks:   192,    // 3 seconds plant time (192 ticks at 64Hz)
		MagazineSize: 1,
	},
}

func GetWeaponSpec(id WeaponID) (WeaponSpecification, bool) {
	if !id.IsValid() {
		return WeaponSpecification{}, false
	}
	spec := weaponRegistry[id]
	if spec.ID == WeaponNone {
		return WeaponSpecification{}, false
	}
	return spec, true
}

func AllBuyableWeapons(team TeamRestriction) []WeaponSpecification {
	result := make([]WeaponSpecification, 0, maxWeaponID)
	for i := WeaponID(1); i < maxWeaponID; i++ {
		spec := weaponRegistry[i]
		if spec.ID == WeaponNone || spec.Price == 0 {
			continue
		}
		if spec.TeamAllowed == TeamBoth || spec.TeamAllowed == team {
			result = append(result, spec)
		}
	}
	return result
}

func init() {
	for id := WeaponID(1); id < maxWeaponID; id++ {
		spec := weaponRegistry[id]
		if spec.ID != id {
			panic(fmt.Sprintf("weaponRegistry invariant violated: missing or mismatched WeaponID %d", id))
		}
		if spec.CycleTicks == 0 {
			panic(fmt.Sprintf("weaponRegistry invariant violated: WeaponID %d has zero CycleTicks", id))
		}
	}
}
