package engine

import (
	"app/game/domain/entity"
	vo "app/game/domain/valueobject"
	"testing"
)

func arena(t *testing.T) (*entity.Room, *entity.Player, *entity.Player) {
	t.Helper()
	m := entity.NewGameMap("test", 1024, 1024, 64, nil, []vo.Vec3{{X: 100, Y: 100}}, []vo.Vec3{{X: 300, Y: 100}})
	r := entity.NewRoom("test", "test", "", m, entity.DefaultCompetitiveRules())
	r.Phase = entity.PhaseLive
	r.CurrentTick = 100
	a, e := r.AddPlayer("aaaaaaaaaaaaaaaa", "Shooter", entity.TeamTerrorist)
	if e != nil {
		t.Fatal(e)
	}
	b, e := r.AddPlayer("bbbbbbbbbbbbbbbb", "Target", entity.TeamCounterTerrorist)
	if e != nil {
		t.Fatal(e)
	}
	a.Pos = vo.Vec3{X: 100, Y: 100}
	b.Pos = vo.Vec3{X: 300, Y: 100}
	a.AimAngle = 0
	return r, a, b
}
func TestFireWeaponDamagesEnemy(t *testing.T) {
	r, a, b := arena(t)
	clip := a.Loadout.ActiveWeapon().ClipAmmo
	traces, hits := FireWeapon(a, r.CurrentTick, r)
	if len(traces) != 1 || len(hits) != 1 || b.HP >= 100 || a.Loadout.ActiveWeapon().ClipAmmo != clip-1 {
		t.Fatalf("traces=%v hits=%v HP=%d", traces, hits, b.HP)
	}
}
func TestPointBlankShotDamagesEnemy(t *testing.T) {
	r, a, b := arena(t)
	b.Pos.X = 132
	_, hits := FireWeapon(a, r.CurrentTick, r)
	if len(hits) != 1 || b.HP >= 100 {
		t.Fatalf("point blank missed: hits=%v hp=%d", hits, b.HP)
	}
}
func TestSolidWallStopsDamage(t *testing.T) {
	r, a, b := arena(t)
	r.Map = entity.NewGameMap("wall", 1024, 1024, 64, []entity.Wall{{ID: 1, MinX: 200, MinY: 0, MaxX: 220, MaxY: 500, BlocksLOS: true}}, nil, nil)
	_, hits := FireWeapon(a, r.CurrentTick, r)
	if len(hits) != 0 || b.HP != 100 {
		t.Fatal("shot passed solid wall")
	}
}
