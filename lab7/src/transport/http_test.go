package transport

import (
	ep "devops/hotel/endpoint"
	"devops/hotel/service"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestHTTP(t *testing.T) {
	h := NewHTTP(ep.New(service.New()))
	cases := []struct {
		method, path, body string
		status             int
	}{
		{"POST", "/rooms", `{"hotel_name":"Kavkaz","room_number":"201","price_per_night":3500,"capacity":2}`, 201},
		{"GET", "/rooms/1", "", 200}, {"POST", "/rooms/1/check-in", "", 200},
		{"POST", "/rooms/1/check-in", "", 409}, {"GET", "/rooms/missing", "", 404},
		{"POST", "/rooms", `{}`, 400}, {"POST", "/rooms", `{} {}`, 400},
		{"DELETE", "/rooms/1", "", 405}, {"GET", "/rooms/1/extra", "", 404},
	}
	for _, c := range cases {
		w := httptest.NewRecorder()
		h.ServeHTTP(w, httptest.NewRequest(c.method, c.path, strings.NewReader(c.body)))
		if w.Code != c.status {
			t.Errorf("%s %s: got %d want %d body %s", c.method, c.path, w.Code, c.status, w.Body.String())
		}
	}
}
