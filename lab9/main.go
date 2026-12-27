package main

import (
	"encoding/json"
	"fmt"
	"math"
	"net/http"
	"os"
	"strconv"
	"time"
)

// Each route uses the conversion coefficient for the requested units.
func convert(factor float64) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		raw := r.URL.Query().Get("value")
		value, err := strconv.ParseFloat(raw, 64)
		answer := value * factor
		if err != nil || math.IsNaN(answer) || math.IsInf(answer, 0) {
			http.Error(w, "value must be a finite number", http.StatusBadRequest)
			return
		}
		w.Header().Set("Content-Type", "application/json")
		_ = json.NewEncoder(w).Encode(map[string]float64{"result": answer})
	}
}
func handler() http.Handler {
	m := http.NewServeMux()
	m.HandleFunc("GET /m-to-ft", convert(1/0.3048))
	m.HandleFunc("GET /ft-to-m", convert(0.3048))
	m.HandleFunc("GET /km-to-mi", convert(1/1.609344))
	m.HandleFunc("GET /health", func(w http.ResponseWriter, r *http.Request) {
		if os.Getenv("BROKEN_HEALTH") == "1" {
			http.Error(w, "unhealthy", 500)
			return
		}
		fmt.Fprintln(w, "ok")
	})
	return m
}
func main() {
	// A dedicated probe works even with no shell or wget in scratch.
	if len(os.Args) > 1 && os.Args[1] == "healthcheck" {
		c := http.Client{Timeout: 2 * time.Second}
		r, e := c.Get("http://127.0.0.1:8080/health")
		if e != nil {
			os.Exit(1)
		}
		defer r.Body.Close()
		if r.StatusCode != http.StatusOK {
			os.Exit(1)
		}
		return
	}
	s := http.Server{Addr: ":8080", Handler: handler(), ReadHeaderTimeout: 5 * time.Second}
	if e := s.ListenAndServe(); e != nil {
		fmt.Fprintln(os.Stderr, e)
		os.Exit(1)
	}
}
