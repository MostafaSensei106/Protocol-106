package engine

import (
	"app/game/domain/entity"
	vo "app/game/domain/valueobject"
	"app/game/infrastructure/maploader"
	"math"
	"testing"
)

func TestBotFillAndHumanReplacement(t *testing.T) {
	m, _ := maploader.NewEmbeddedMapLoader(nil).LoadMap("de_dust2")
	r := entity.NewRoom("r", "test", "", m, entity.DefaultCompetitiveRules())
	_, err := r.AddPlayer("human00000000001", "Human", entity.TeamSpectator)
	if err != nil {
		t.Fatal(err)
	}
	s := NewRoomSimulator(r, nil)
	s.Step()
	if len(r.Players) != 4 {
		t.Fatalf("want four players, got %d", len(r.Players))
	}
	a, b := r.TeamCounts()
	if a != 2 || b != 2 {
		t.Fatalf("unbalanced teams %d %d", a, b)
	}
	for i, id := range []string{"human00000000002", "human00000000003", "human00000000004"} {
		if _, err := r.AddPlayer(id, "Human", entity.TeamSpectator); err != nil {
			t.Fatal(err)
		}
		s.Step()
		bots := 0
		for _, p := range r.Players {
			if p.IsBot {
				bots++
			}
		}
		if bots != 2-i || len(r.Players) != 4 {
			t.Fatalf("bots=%d total=%d", bots, len(r.Players))
		}
	}
	if _, err := r.AddPlayer("human00000000005", "Full", entity.TeamSpectator); err != entity.ErrRoomFull {
		t.Fatal("full human room accepted player")
	}
}
func TestBotsDoNotShootThroughWallsAndNavigate(t *testing.T) {
	r, a, b := arena(t)
	r.Rules.FillBots = false
	a.IsBot = true
	b.Pos = vo.Vec3{X: 400, Y: 100}
	r.Map = entity.NewGameMap("nav", 1024, 1024, 64, []entity.Wall{{ID: 1, MinX: 220, MinY: 32, MaxX: 260, MaxY: 400, BlocksLOS: true}}, []vo.Vec3{{X: 100, Y: 100}}, []vo.Vec3{{X: 400, Y: 100}})
	s := NewRoomSimulator(r, nil)
	input := s.botInput(a, 100)
	if input.IsFiring {
		t.Fatal("bot fired at unseen target")
	}
	path := findPath(a.Pos, b.Pos, r)
	if len(path) == 0 {
		t.Fatal("no path around wall")
	}
	for _, p := range path {
		if p.X > 204 && p.X < 276 && p.Y > 16 && p.Y < 416 {
			t.Fatalf("path inside wall: %v", p)
		}
	}
	for i := 0; i < 500; i++ {
		s.Step()
		if a.Pos.X > 204 && a.Pos.X < 276 && a.Pos.Y > 16 && a.Pos.Y < 416 {
			t.Fatalf("bot entered wall: %v", a.Pos)
		}
	}
}
func TestTrainingTargetsRespawnAndDoNotAttack(t *testing.T) {
	m, _ := maploader.NewEmbeddedMapLoader(nil).LoadMap("training")
	rules := entity.DefaultCompetitiveRules()
	rules.Mode = "training"
	rules.InfiniteMoney = true
	r := entity.NewRoom("train", "train", "", m, rules)
	p, _ := r.AddPlayer("human00000000001", "Human", entity.TeamSpectator)
	s := NewRoomSimulator(r, nil)
	s.Step()
	if len(r.Players) != 4 {
		t.Fatal("missing training targets")
	}
	var target *entity.Player
	for _, b := range r.Players {
		if b.IsBot {
			target = b
			if s.botInput(b, r.CurrentTick).IsFiring {
				t.Fatal("target attacks")
			}
		}
	}
	target.IsAlive = false
	target.HP = 0
	for i := 0; i < 132; i++ {
		s.Step()
	}
	if !target.IsAlive || target.HP != 100 {
		t.Fatal("target did not respawn")
	}
	if p.HP != 100 || p.Money != 16000 {
		t.Fatal("training player state invalid")
	}
	if r.TScore != 0 || r.CTScore != 0 {
		t.Fatal("training awarded round")
	}
}
func TestSemiAutomaticRequiresReleaseAndAutomaticRepeats(t *testing.T) {
	for _, automatic := range []bool{false, true} {
		r, a, _ := arena(t)
		r.Rules.FillBots = false
		r.Phase = entity.PhaseWarmup
		r.PhaseEndTick = 100000
		id := vo.WeaponGlock
		if automatic {
			id = vo.WeaponAK47
		}
		spec, _ := vo.GetWeaponSpec(id)
		a.Loadout.Secondary = &entity.WeaponInstance{ID: id, ClipAmmo: spec.MagazineSize, ReserveAmmo: 90}
		a.Loadout.ActiveSlot = vo.SlotSecondary
		s := NewRoomSimulator(r, nil)
		s.EnqueueInput(a.ID, entity.PlayerInput{Seq: 1, ClientTick: r.CurrentTick, IsFiring: true})
		for i := 0; i < 35; i++ {
			s.Step()
		}
		used := int(spec.MagazineSize - a.Loadout.ActiveWeapon().ClipAmmo)
		if !automatic && used != 1 {
			t.Fatalf("pistol fired %d times while held", used)
		}
		if automatic && used < 3 {
			t.Fatal("automatic did not repeat")
		}
		s.EnqueueInput(a.ID, entity.PlayerInput{Seq: 2})
		s.Step()
		s.EnqueueInput(a.ID, entity.PlayerInput{Seq: 3, ClientTick: r.CurrentTick, IsFiring: true})
		s.Step()
		if int(spec.MagazineSize-a.Loadout.ActiveWeapon().ClipAmmo) <= used {
			t.Fatal("release did not rearm trigger")
		}
	}
}
func TestArmorReloadAndKill(t *testing.T) {
	r, a, b := arena(t)
	b.Armor = 100
	_, hits := FireWeapon(a, r.CurrentTick, r)
	if len(hits) != 1 || b.HP >= 100 || b.Armor >= 100 {
		t.Fatal("armor hit missing")
	}
	a.Loadout.ActiveWeapon().ClipAmmo = 0
	r.CurrentTick += 20
	FireWeapon(a, r.CurrentTick, r)
	if a.ReloadFinishTick == 0 {
		t.Fatal("empty gun did not reload")
	}
	s := NewRoomSimulator(r, nil)
	s.finishReload(a)
	if a.Loadout.ActiveWeapon().ClipAmmo == 0 {
		t.Fatal("reload did not replenish magazine")
	}
	a.NextAttackTick = 0
	b.HP = 1
	b.Armor = 0
	_, hits = FireWeapon(a, r.CurrentTick, r)
	if len(hits) != 1 || !hits[0].Killed || b.IsAlive || a.Kills != 1 {
		t.Fatal("kill not recorded")
	}
}
func TestLagCompensatedShotAndWoodPenetration(t *testing.T) {
	r, a, b := arena(t)
	b.RecordSnapshot(90)
	b.Pos.Y = 300
	_, hits := FireWeapon(a, 90, r)
	if len(hits) != 1 {
		t.Fatal("historical position was not hit")
	}
	r.CurrentTick += 30
	a.NextAttackTick = 0
	b.Pos.Y = 100
	r.Map = entity.NewGameMap("wood", 1024, 1024, 64, []entity.Wall{{ID: 1, MinX: 200, MinY: 0, MaxX: 210, MaxY: 500, Material: entity.MaterialWood, Thickness: 10, BlocksLOS: true}}, nil, nil)
	_, hits = FireWeapon(a, r.CurrentTick, r)
	if len(hits) != 1 || !hits[0].Wallbang {
		t.Fatal("wood penetration failed")
	}
}
func TestAxisAlignedRayOnWallBoundary(t *testing.T) {
	w := entity.Wall{MinX: 100, MinY: 100, MaxX: 120, MaxY: 200}
	distance, _, hit := intersectRayAABB(vo.Vec3{X: 100, Y: 50}, vo.Vec3{Y: 1}, w, 300)
	if !hit || math.IsNaN(distance) || distance != 50 {
		t.Fatalf("invalid vertical intersection: %v %v", distance, hit)
	}
}
