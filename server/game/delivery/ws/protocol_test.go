package ws

import (
	"app/game/domain/entity"
	"app/game/domain/valueobject"
	"encoding/binary"
	"math"
	"testing"
)

func TestClientInputWireLayout(t *testing.T) {
	b := make([]byte, ClientInputSize)
	b[0] = byte(MsgClientInput)
	binary.BigEndian.PutUint32(b[1:], 0x12345678)
	binary.BigEndian.PutUint64(b[5:], 99)
	binary.BigEndian.PutUint32(b[13:], math.Float32bits(1))
	binary.BigEndian.PutUint32(b[17:], math.Float32bits(-1))
	binary.BigEndian.PutUint32(b[25:], math.Float32bits(0.5))
	b[33] = 5
	b[34] = 4
	p, err := DecodeClientInput(b)
	if err != nil || p.Seq != 0x12345678 || p.ClientTick != 99 || p.MoveX != 1 || p.MoveY != -1 || p.AimAngle != 0.5 || !p.IsWalking || p.IsFiring || !p.IsReloading || p.SwitchToSlot != 4 {
		t.Fatalf("decode: %+v %v", p, err)
	}
}
func TestSnapshotVelocityExtension(t *testing.T) {
	m := entity.NewGameMap("test", 1000, 1000, 64, nil, []valueobject.Vec3{{X: 50, Y: 50}}, []valueobject.Vec3{{X: 900, Y: 900}})
	r := entity.NewRoom("test", "test", "", m, entity.DefaultCompetitiveRules())
	p, err := r.AddPlayer("0123456789abcdef", "test", entity.TeamTerrorist)
	if err != nil {
		t.Fatal(err)
	}
	p.Vel = valueobject.Vec3{X: 80, Y: -40}
	b := encodePersonalizedSnapshot(r, p, 65)
	if len(b) != 78 || b[26] != 1 || binary.BigEndian.Uint64(b[1:]) != 65 {
		t.Fatalf("invalid snapshot: %v", b)
	}
	if string(b[27:43]) != p.ID || math.Float32frombits(binary.BigEndian.Uint32(b[66:])) != 80 || math.Float32frombits(binary.BigEndian.Uint32(b[70:])) != -40 {
		t.Fatal("invalid player or velocity layout")
	}
}

func TestInputRejectsOldPacketsAndNonFiniteHeight(t *testing.T) {
	if _, err := DecodeClientInput(make([]byte, 27)); err == nil {
		t.Fatal("accepted old 2D protocol")
	}
	for _, value := range []float32{float32(math.NaN()), float32(math.Inf(1))} {
		data := make([]byte, ClientInputSize)
		data[0] = byte(MsgClientInput)
		binary.BigEndian.PutUint32(data[21:], math.Float32bits(value))
		if _, err := DecodeClientInput(data); err == nil {
			t.Fatal("accepted non-finite Z input")
		}
	}
}
