package http

import (
	"app/game/delivery/ws"
	"app/game/domain/entity"
	"app/game/usecase/lobby"
	"crypto/rand"
	"encoding/hex"
	"github.com/coder/websocket"
	"net/http"
	"strings"
)

func Socket(lobbySvc *lobby.LobbyService) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodGet {
			http.Error(w, "method not allowed", 405)
			return
		}
		roomID := r.PathValue("roomId")
		room, hub, err := lobbySvc.GetHub(roomID)
		if err != nil || hub == nil {
			http.Error(w, "room not found", 404)
			return
		}
		name := strings.TrimSpace(r.URL.Query().Get("name"))
		if name == "" {
			name = "Player"
		}
		if len(name) > 64 {
			http.Error(w, "name too long", 400)
			return
		}
		// Reject failed handshakes before replacing a bot or occupying a seat.
		conn, err := websocket.Accept(w, r, nil)
		if err != nil {
			return
		}
		playerID := newPlayerID16()
		room.Mu.Lock()
		_, err = room.AddPlayer(playerID, name, entity.TeamSpectator)
		room.Mu.Unlock()
		if err != nil {
			_ = conn.Close(websocket.StatusPolicyViolation, err.Error())
			return
		}
		conn.SetReadLimit(1024)
		hub.RegisterClient(&ws.ClientConn{PlayerID: playerID, RoomID: roomID, Conn: conn, SendCh: make(chan []byte, 64)})
	})
}

func newPlayerID16() string {
	b := make([]byte, 8)
	if _, err := rand.Read(b); err != nil {
		panic(err)
	}
	return hex.EncodeToString(b)
}
