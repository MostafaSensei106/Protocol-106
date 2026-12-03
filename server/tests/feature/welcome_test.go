package feature_test

import (
	"app/tests"
	"testing"
)

func TestServerDescribesGameTransport(t *testing.T) {
	tests.New(t).GetJSON("/").AssertOK().AssertJSON(map[string]any{"name": "Protocol 106", "protocolVersion": 3, "transport": "websocket"})
}
