package ws

import (
	"encoding/binary"
	"errors"
	"math"

	"app/game/domain/entity"
	"app/game/domain/valueobject"
)

type MsgType uint8

const (
	// Client -> Server
	MsgClientInput MsgType = 0x01
	MsgClientBuy   MsgType = 0x02
	MsgClientPing  MsgType = 0x03

	// Server -> Client
	MsgServerWelcome    MsgType = 0x10
	MsgServerSnapshot   MsgType = 0x11
	MsgServerEvents     MsgType = 0x12
	MsgServerPong       MsgType = 0x13
	MsgServerMatchState MsgType = 0x14
)

var ErrInvalidPacket = errors.New("invalid binary packet")

const (
	ProtocolVersion    = 3
	ClientInputSize    = 35
	SnapshotHeaderSize = 27
	PlayerRecordSize   = 39
	VelocitySize       = 12
)

// Big endian: type, seq, tick, move XYZ, yaw, pitch, flags, slot.
func DecodeClientInput(data []byte) (entity.PlayerInput, error) {
	if len(data) != ClientInputSize || MsgType(data[0]) != MsgClientInput {
		return entity.PlayerInput{}, ErrInvalidPacket
	}
	values := [5]float64{}
	for i := range values {
		values[i] = float64(math.Float32frombits(binary.BigEndian.Uint32(data[13+i*4:])))
		if math.IsNaN(values[i]) || math.IsInf(values[i], 0) {
			return entity.PlayerInput{}, ErrInvalidPacket
		}
	}
	for i := 0; i < 3; i++ {
		values[i] = math.Max(-1, math.Min(1, values[i]))
	}
	flags, slot := data[33], valueobject.ItemSlot(data[34])
	if flags & ^byte(7) != 0 || slot > valueobject.SlotC4 {
		return entity.PlayerInput{}, ErrInvalidPacket
	}
	return entity.PlayerInput{Seq: binary.BigEndian.Uint32(data[1:]), ClientTick: binary.BigEndian.Uint64(data[5:]), MoveX: values[0], MoveY: values[1], MoveZ: values[2], AimAngle: math.Remainder(values[3], 2*math.Pi), AimPitch: math.Max(-math.Pi/2, math.Min(math.Pi/2, values[4])), IsWalking: flags&1 != 0, IsFiring: flags&2 != 0, IsReloading: flags&4 != 0, SwitchToSlot: slot}, nil
}
func DecodeClientBuy(data []byte) (valueobject.WeaponID, error) {
	if len(data) < 2 || MsgType(data[0]) != MsgClientBuy {
		return valueobject.WeaponNone, ErrInvalidPacket
	}
	return valueobject.WeaponID(data[1]), nil
}
