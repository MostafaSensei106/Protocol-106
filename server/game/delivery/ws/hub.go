package ws

import (
	"context"
	"encoding/binary"
	"encoding/json"
	"math"
	"sync"
	"time"

	"app/game/domain/entity"
	"app/game/usecase/engine"
	"github.com/coder/websocket"
)

type ClientConn struct {
	PlayerID string
	RoomID   string
	Conn     *websocket.Conn
	SendCh   chan []byte
}

type RoomHub struct {
	mu        sync.RWMutex
	room      *entity.Room
	simulator *engine.RoomSimulator
	clients   map[string]*ClientConn
	cancel    context.CancelFunc
}

func NewRoomHub(room *entity.Room) *RoomHub {
	hub := &RoomHub{
		room:    room,
		clients: make(map[string]*ClientConn, room.Rules.MaxPlayers),
	}
	hub.simulator = engine.NewRoomSimulator(room, hub.onTickCompleted)
	return hub
}

func (h *RoomHub) Start(parentCtx context.Context) {
	ctx, cancel := context.WithCancel(parentCtx)
	h.cancel = cancel
	go h.simulator.Run(ctx)
}

func (h *RoomHub) Stop() {
	if h.cancel != nil {
		h.cancel()
	}
	h.mu.RLock()
	defer h.mu.RUnlock()
	for _, client := range h.clients {
		_ = client.Conn.CloseNow()
	}
}

func (h *RoomHub) RegisterClient(c *ClientConn) {
	h.mu.Lock()
	h.clients[c.PlayerID] = c
	h.mu.Unlock()

	// Send initial welcome & map geometry JSON once on join
	h.sendWelcomePacket(c)

	go h.writePump(c)
	h.readPump(c)
}

func (h *RoomHub) UnregisterClient(playerID string) {
	h.mu.Lock()
	if client, exists := h.clients[playerID]; exists {
		close(client.SendCh)
		delete(h.clients, playerID)
	}
	h.mu.Unlock()

	h.room.Mu.Lock()
	delete(h.room.Players, playerID)
	h.room.Mu.Unlock()
}

func (h *RoomHub) sendWelcomePacket(c *ClientConn) {
	h.room.Mu.RLock()
	welcomePayload := map[string]any{
		"type":            "welcome",
		"protocolVersion": ProtocolVersion,
		"mode":            h.room.Rules.Mode,
		"playerId":        c.PlayerID,
		"tickRate":        entity.TickRate,
		"map": map[string]any{
			"name":   h.room.Map.Name,
			"width":  h.room.Map.Width,
			"height": h.room.Map.Height,
			"depth":  h.room.Map.Depth,
			"upAxis": "z",
			"walls":  h.room.Map.Walls,
		},
	}
	h.room.Mu.RUnlock()

	if raw, err := json.Marshal(welcomePayload); err == nil {
		pkt := make([]byte, 1+len(raw))
		pkt[0] = byte(MsgServerWelcome)
		copy(pkt[1:], raw)
		select {
		case c.SendCh <- pkt:
		default:
		}
	}
}

func (h *RoomHub) readPump(c *ClientConn) {
	defer func() {
		h.UnregisterClient(c.PlayerID)
		_ = c.Conn.Close(websocket.StatusNormalClosure, "disconnected")
	}()

	for {
		ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
		msgType, data, err := c.Conn.Read(ctx)
		cancel()
		if err != nil {
			return
		}
		if msgType != websocket.MessageBinary || len(data) == 0 {
			continue
		}

		switch MsgType(data[0]) {
		case MsgClientInput:
			if input, err := DecodeClientInput(data); err == nil {
				h.simulator.EnqueueInput(c.PlayerID, input)
			}
		case MsgClientPing:
			if len(data) == 9 {
				pong := append([]byte(nil), data...)
				pong[0] = byte(MsgServerPong)
				h.send(c, pong)
			}
		case MsgClientBuy:
			if weaponID, err := DecodeClientBuy(data); err == nil {
				h.room.Mu.Lock()
				err := h.room.BuyWeapon(c.PlayerID, weaponID)
				reason := "Equipment purchased"
				if err != nil {
					reason = err.Error()
				}
				raw, _ := json.Marshal(map[string]any{"Action": map[string]any{"success": err == nil, "reason": reason}})
				h.room.Mu.Unlock()
				h.send(c, append([]byte{byte(MsgServerEvents)}, raw...))
			}
		}
	}
}

func (h *RoomHub) writePump(c *ClientConn) {
	for msg := range c.SendCh {
		ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
		err := c.Conn.Write(ctx, websocket.MessageBinary, msg)
		cancel()
		if err != nil {
			_ = c.Conn.CloseNow()
			return
		}
	}
}

func (h *RoomHub) onTickCompleted(room *entity.Room, res engine.TickResult) {
	h.mu.RLock()
	if len(h.clients) == 0 {
		h.mu.RUnlock()
		return
	}
	clientsSnapshot := make([]*ClientConn, 0, len(h.clients))
	for _, c := range h.clients {
		clientsSnapshot = append(clientsSnapshot, c)
	}
	defer h.mu.RUnlock()

	// Broadcast combat events immediately (traces, hits, explosions, round end)
	if len(res.Traces) > 0 || len(res.Hits) > 0 || len(res.Explosions) > 0 || res.RoundEvent != nil {
		if raw, err := json.Marshal(res); err == nil {
			evtPkt := make([]byte, 1+len(raw))
			evtPkt[0] = byte(MsgServerEvents)
			copy(evtPkt[1:], raw)
			for _, c := range clientsSnapshot {
				select {
				case c.SendCh <- evtPkt:
				default:
				}
			}
		}
	}

	// Broadcast personalized binary world state at 32Hz (every 2 ticks)
	if res.Tick%2 != 0 {
		return
	}

	room.Mu.RLock()
	defer room.Mu.RUnlock()

	for _, client := range clientsSnapshot {
		viewer, exists := room.Players[client.PlayerID]
		if !exists {
			continue
		}
		if res.Tick%16 == 0 {
			state, _ := json.Marshal(matchState(room, viewer))
			select {
			case client.SendCh <- append([]byte{byte(MsgServerMatchState)}, state...):
			default:
			}
		}
		pkt := encodePersonalizedSnapshot(room, viewer, res.Tick)
		select {
		case client.SendCh <- pkt:
		default:
			// Drop packet if client buffer is congested (prevents head-of-line blocking)
		}
	}
}

func encodePersonalizedSnapshot(room *entity.Room, viewer *entity.Player, tick uint64) []byte {
	visiblePlayers := make([]*entity.Player, 0, len(room.Players))

	for _, target := range room.Players {
		if target.ID == viewer.ID || !viewer.IsAlive || viewer.Team == entity.TeamSpectator || target.Team == viewer.Team {
			visiblePlayers = append(visiblePlayers, target)
			continue
		}
		// Server-Side Fog of War: only include enemy if viewer has direct Line of Sight
		if target.IsAlive && engine.HasLineOfSight(viewer.Pos, target.Pos, room) {
			visiblePlayers = append(visiblePlayers, target)
		}
	}

	buf := make([]byte, SnapshotHeaderSize+len(visiblePlayers)*PlayerRecordSize+VelocitySize)
	buf[0] = byte(MsgServerSnapshot)
	binary.BigEndian.PutUint64(buf[1:9], tick)
	binary.BigEndian.PutUint32(buf[9:13], viewer.LastProcessedSeq)
	buf[13] = byte(room.Phase)
	binary.BigEndian.PutUint16(buf[14:16], uint16(room.TScore))
	binary.BigEndian.PutUint16(buf[16:18], uint16(room.CTScore))
	binary.BigEndian.PutUint16(buf[18:20], uint16(viewer.Money))
	buf[20] = uint8(viewer.HP)
	buf[21] = uint8(viewer.Armor)

	wep := viewer.Loadout.ActiveWeapon()
	buf[22] = wep.ClipAmmo
	binary.BigEndian.PutUint16(buf[23:25], wep.ReserveAmmo)
	buf[25] = byte(wep.ID)
	buf[26] = uint8(len(visiblePlayers))

	offset := 27
	for _, p := range visiblePlayers {
		copy(buf[offset:offset+16], p.ID)
		buf[offset+16] = byte(p.Team)
		if p.IsAlive {
			buf[offset+17] = 1
		}
		binary.BigEndian.PutUint32(buf[offset+18:offset+22], math.Float32bits(float32(p.Pos.X)))
		binary.BigEndian.PutUint32(buf[offset+22:offset+26], math.Float32bits(float32(p.Pos.Y)))
		binary.BigEndian.PutUint32(buf[offset+26:offset+30], math.Float32bits(float32(p.Pos.Z)))
		binary.BigEndian.PutUint32(buf[offset+30:offset+34], math.Float32bits(float32(p.AimAngle)))
		binary.BigEndian.PutUint32(buf[offset+34:offset+38], math.Float32bits(float32(p.AimPitch)))
		buf[offset+38] = byte(p.Loadout.ActiveWeapon().ID)
		offset += PlayerRecordSize
	}

	binary.BigEndian.PutUint32(buf[offset:offset+4], math.Float32bits(float32(viewer.Vel.X)))
	binary.BigEndian.PutUint32(buf[offset+4:offset+8], math.Float32bits(float32(viewer.Vel.Y)))
	binary.BigEndian.PutUint32(buf[offset+8:offset+12], math.Float32bits(float32(viewer.Vel.Z)))
	return buf
}

// Match metadata changes independently of the fixed-size movement protocol.
func matchState(r *entity.Room, p *entity.Player) map[string]any {
	players := make([]map[string]any, 0, len(r.Players))
	for _, other := range r.Players {
		players = append(players, map[string]any{"id": other.ID, "name": other.Name, "team": other.Team, "isBot": other.IsBot, "alive": other.IsAlive, "kills": other.Kills, "deaths": other.Deaths})
	}
	inventory := []map[string]any{}
	add := func(slot int, id uint8, count uint8) {
		if id > 0 {
			inventory = append(inventory, map[string]any{"slot": slot, "weaponId": id, "count": count})
		}
	}
	add(1, uint8(p.Loadout.Primary.ID), 1)
	add(2, uint8(p.Loadout.Secondary.ID), 1)
	add(3, 1, 1)
	if p.Loadout.HECount > 0 {
		add(4, 26, p.Loadout.HECount)
	}
	if p.Loadout.FlashCount > 0 {
		add(4, 27, p.Loadout.FlashCount)
	}
	if p.Loadout.SmokeCount > 0 {
		add(4, 28, p.Loadout.SmokeCount)
	}
	zone := r.Map.BuyZoneT
	if p.Team == entity.TeamCounterTerrorist {
		zone = r.Map.BuyZoneCT
	}
	buyAllowed := p.IsAlive && (r.Rules.Mode == "training" || r.Phase == entity.PhaseWarmup || (zone.Contains(p.Pos) && (r.Phase == entity.PhaseFreezeTime || r.Phase == entity.PhaseLive && r.CurrentTick-r.PhaseStartTick <= r.Rules.BuyTimeTicks)))
	return map[string]any{"tick": r.CurrentTick, "phaseEndTick": r.PhaseEndTick, "reloadFinishTick": p.ReloadFinishTick, "buyAllowed": buyAllowed, "mode": r.Rules.Mode, "players": players, "inventory": inventory, "round": r.RoundNumber}
}

func (h *RoomHub) send(c *ClientConn, data []byte) {
	h.mu.RLock()
	defer h.mu.RUnlock()
	if h.clients[c.PlayerID] != c {
		return
	}
	select {
	case c.SendCh <- data:
	default:
	}
}
