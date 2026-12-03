package rooms

import (
	"app/game/domain/entity"
	"app/services"
	"go.laravel.com/validation"
	"go.laravel.com/validation/rule"
	"go.laravel.com/web"
	"net/http"
)

type CreateRoom struct {
	Name          string `json:"name"`
	Mode          string `json:"mode"`
	MapName       string `json:"mapName"`
	FriendlyFire  bool   `json:"friendlyFire"`
	InfiniteMoney bool   `json:"infiniteMoney"`
}

func (f *CreateRoom) Rules() validation.Rules {
	return validation.For(f,
		rule.Field(&f.Name, rule.Max(64)),
		rule.Field(&f.Mode, rule.In("competitive", "training")),
		rule.Field(&f.MapName, rule.In("de_dust2", "training")),
	)
}

type Summary struct {
	ID         string `json:"id"`
	Name       string `json:"name"`
	MapName    string `json:"mapName"`
	Players    int    `json:"players"`
	Bots       int    `json:"bots"`
	MaxPlayers int    `json:"maxPlayers"`
	Mode       string `json:"mode"`
}

func Index(r *web.Request) *web.Response {
	rooms, err := services.From(r).Lobby.ListRooms(r)
	if err != nil {
		return web.Fail(err)
	}
	out := make([]Summary, 0, len(rooms))
	for _, room := range rooms {
		room.Mu.RLock()
		summary := Summary{ID: room.ID, Name: room.Name, MapName: room.Map.Name, MaxPlayers: room.Rules.MaxPlayers, Mode: room.Rules.Mode}
		for _, p := range room.Players {
			if p.IsBot {
				summary.Bots++
			} else {
				summary.Players++
			}
		}
		room.Mu.RUnlock()
		out = append(out, summary)
	}
	return web.JSON(out)
}

func Store(r *web.Request) *web.Response {
	form, err := r.Validate[CreateRoom]()
	if err != nil {
		return web.Fail(err)
	}
	if form.Name == "" {
		form.Name = "Classic 2 vs 2"
	}
	rules := entity.DefaultCompetitiveRules()
	if form.Mode != "" {
		rules.Mode = form.Mode
	}
	rules.FriendlyFire = form.FriendlyFire
	rules.InfiniteMoney = form.InfiniteMoney
	room, err := services.From(r).Lobby.CreateRoom(r, form.Name, form.MapName, rules)
	if err != nil {
		return web.JSON(map[string]string{"error": err.Error()}).WithStatus(http.StatusBadRequest)
	}
	return web.JSON(map[string]string{"id": room.ID, "name": room.Name, "mapName": room.Map.Name}).WithStatus(http.StatusCreated)
}
