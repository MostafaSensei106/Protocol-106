package feature_test

import (
	"app/tests"
	"testing"
)

func TestRoomCreationAndListing(t *testing.T) {
	client := tests.New(t)
	client.PostJSON("/api/rooms", map[string]any{"name": "Practice", "mode": "training"}).AssertCreated().AssertJSON(map[string]any{"name": "Practice", "mapName": "training"})
	client.GetJSON("/api/rooms").AssertOK().AssertSee("Practice").AssertSee("training")
	client.GetJSON("/api/health").AssertOK().AssertJSON(map[string]any{"tickRate": 64, "protocolVersion": 3})
}

func TestRoomCreationRejectsUnknownModesAndMaps(t *testing.T) {
	client := tests.New(t)
	client.PostJSON("/api/rooms", map[string]any{"mode": "invalid"}).AssertStatus(422)
	client.PostJSON("/api/rooms", map[string]any{"mapName": "../../secret"}).AssertStatus(422)
}

func TestUnknownSocketRoomIsNotFound(t *testing.T) {
	tests.New(t).Get("/ws/missing").AssertNotFound()
}
