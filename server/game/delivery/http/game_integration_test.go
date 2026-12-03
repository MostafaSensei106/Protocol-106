package http

import (
	"context"
	"encoding/binary"
	"encoding/json"
	"math"
	"net"
	stdhttp "net/http"
	"sync"
	"testing"
	"time"

	"app/game/domain/entity"
	vo "app/game/domain/valueobject"
	"app/game/infrastructure/maploader"
	"app/game/infrastructure/memory"
	"app/game/usecase/lobby"
	"github.com/coder/websocket"
)

// An actual HTTP/WebSocket handshake over net.Pipe: no operating-system port required.
type pipeListener struct {
	connections chan net.Conn
	done        chan struct{}
	once        sync.Once
}

func (l *pipeListener) Accept() (net.Conn, error) {
	select {
	case conn := <-l.connections:
		return conn, nil
	case <-l.done:
		return nil, net.ErrClosed
	}
}
func (l *pipeListener) Close() error   { l.once.Do(func() { close(l.done) }); return nil }
func (l *pipeListener) Addr() net.Addr { return &net.TCPAddr{IP: net.IPv4(127, 0, 0, 1), Port: 8080} }
func TestTwoWebSocketPlayersConfirmDamage(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 6*time.Second)
	defer cancel()
	service := lobby.NewLobbyService(ctx, memory.NewInMemoryRoomStore(), maploader.NewEmbeddedMapLoader(nil))
	rules := entity.DefaultCompetitiveRules()
	rules.FillBots = false
	rules.WarmupTicks = 100000
	room, err := service.CreateRoom(ctx, "test", "de_dust2", rules)
	if err != nil {
		t.Fatal(err)
	}
	listener := &pipeListener{connections: make(chan net.Conn), done: make(chan struct{})}
	server := &stdhttp.Server{Handler: socketRouter(service)}
	go func() { _ = server.Serve(listener) }()
	defer server.Close()
	transport := &stdhttp.Transport{DialContext: func(ctx context.Context, _, _ string) (net.Conn, error) {
		a, b := net.Pipe()
		select {
		case listener.connections <- b:
			return a, nil
		case <-ctx.Done():
			a.Close()
			b.Close()
			return nil, ctx.Err()
		}
	}}
	defer transport.CloseIdleConnections()
	dial := func(name string) (*websocket.Conn, string) {
		t.Helper()
		conn, _, err := websocket.Dial(ctx, "ws://arena/ws/"+room.ID+"?name="+name, &websocket.DialOptions{HTTPClient: &stdhttp.Client{Transport: transport}})
		if err != nil {
			t.Fatal(err)
		}
		conn.SetReadLimit(1 << 20)
		_, data, err := conn.Read(ctx)
		if err != nil || len(data) < 2 || data[0] != 16 {
			t.Fatalf("welcome: %v %v", data, err)
		}
		var welcome struct {
			PlayerID        string `json:"playerId"`
			ProtocolVersion int    `json:"protocolVersion"`
		}
		if err = json.Unmarshal(data[1:], &welcome); err != nil || welcome.ProtocolVersion != 3 {
			t.Fatal("invalid welcome")
		}
		t.Cleanup(func() { conn.CloseNow() })
		return conn, welcome.PlayerID
	}
	attacker, attackerID := dial("Attacker")
	victim, victimID := dial("Victim")
	room.Mu.Lock()
	room.Players[attackerID].Pos = vo.Vec3{X: 100, Y: 600}
	room.Players[victimID].Pos = vo.Vec3{X: 230, Y: 600}
	tick := room.CurrentTick + 1
	room.Mu.Unlock()
	damaged := make(chan bool, 1)
	go func() {
		for {
			_, data, err := victim.Read(ctx)
			if err != nil {
				return
			}
			if len(data) >= 27 && data[0] == 17 && data[20] < 100 {
				damaged <- true
				return
			}
		}
	}()
	input := make([]byte, 35)
	input[0] = 1
	binary.BigEndian.PutUint32(input[1:], 1)
	binary.BigEndian.PutUint64(input[5:], tick)
	binary.BigEndian.PutUint32(input[25:], math.Float32bits(0))
	input[33] = 2
	if err := attacker.Write(ctx, websocket.MessageBinary, input); err != nil {
		t.Fatal(err)
	}
	confirmed := false
	for !confirmed {
		_, data, err := attacker.Read(ctx)
		if err != nil {
			t.Fatal(err)
		}
		if len(data) > 1 && data[0] == 18 {
			var event struct {
				Hits []struct {
					AttackerID string
					VictimID   string
					Damage     int
					ShotID     string
				}
			}
			if err = json.Unmarshal(data[1:], &event); err != nil {
				t.Fatal(err)
			}
			for _, hit := range event.Hits {
				if hit.AttackerID == attackerID && hit.VictimID == victimID && hit.Damage > 0 && hit.ShotID != "" {
					confirmed = true
				}
			}
		}
	}
	select {
	case <-damaged:
	case <-ctx.Done():
		t.Fatal("victim snapshot never reflected damage")
	}
}

func socketRouter(service *lobby.LobbyService) stdhttp.Handler {
	mux := stdhttp.NewServeMux()
	mux.Handle("GET /ws/{roomId}", Socket(service))
	return mux
}
