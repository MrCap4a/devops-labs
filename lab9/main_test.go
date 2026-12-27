package main

import (
	"encoding/json"
	"math"
	"net/http"
	"net/http/httptest"
	"testing"
)

func TestConvert(t *testing.T) {
	for _, c := range []struct {
		path string
		want float64
	}{
		{"/m-to-ft?value=1", 3.280839895}, {"/ft-to-m?value=1", .3048}, {"/km-to-mi?value=1", .621371192},
	} {
		r := httptest.NewRecorder()
		handler().ServeHTTP(r, httptest.NewRequest(http.MethodGet, c.path, nil))
		var v map[string]float64
		if r.Code != 200 || json.Unmarshal(r.Body.Bytes(), &v) != nil || math.Abs(v["result"]-c.want) > 1e-8 {
			t.Fatalf("%s returned %d %s", c.path, r.Code, r.Body)
		}
	}
}
func TestInvalid(t *testing.T) {
	for _, x := range []string{"", "wrong", "NaN", "Inf"} {
		r := httptest.NewRecorder()
		handler().ServeHTTP(r, httptest.NewRequest("GET", "/m-to-ft?value="+x, nil))
		if r.Code != 400 {
			t.Fatalf("%q: %d", x, r.Code)
		}
	}
}
func TestUnhealthy(t *testing.T) {
	t.Setenv("BROKEN_HEALTH", "1")
	r := httptest.NewRecorder()
	handler().ServeHTTP(r, httptest.NewRequest("GET", "/health", nil))
	if r.Code != 500 {
		t.Fatalf("want 500, got %d", r.Code)
	}
}
