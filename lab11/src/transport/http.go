package transport

import (
	"context"
	ep "devops/hotel/endpoint"
	"devops/hotel/service"
	"encoding/json"
	"errors"
	kithttp "github.com/go-kit/kit/transport/http"
	"io"
	"net/http"
	"os"
	"strings"
)

func decodeCreate(_ context.Context, r *http.Request) (interface{}, error) {
	defer r.Body.Close()
	d := json.NewDecoder(io.LimitReader(r.Body, 1<<20))
	d.DisallowUnknownFields()
	var room service.Room
	if err := d.Decode(&room); err != nil {
		return nil, service.ErrInvalid
	}
	var extra interface{}
	if err := d.Decode(&extra); err != io.EOF {
		return nil, service.ErrInvalid
	}
	return ep.CreateRequest{Room: room}, nil
}
func decodeID(_ context.Context, r *http.Request) (interface{}, error) {
	path := strings.Trim(strings.TrimPrefix(r.URL.Path, "/rooms/"), "/")
	id := strings.Split(path, "/")[0]
	if id == "" {
		return nil, service.ErrInvalid
	}
	return ep.IDRequest{ID: id}, nil
}
func encode(_ context.Context, w http.ResponseWriter, response interface{}) error {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	if _, ok := response.(ep.CreateResponse); ok {
		w.WriteHeader(http.StatusCreated)
	}
	return json.NewEncoder(w).Encode(response)
}
func encodeError(_ context.Context, err error, w http.ResponseWriter) {
	code := http.StatusInternalServerError
	message := "internal server error"
	switch {
	case errors.Is(err, service.ErrNotFound):
		code = http.StatusNotFound
		message = err.Error()
	case errors.Is(err, service.ErrInvalid):
		code = http.StatusBadRequest
		message = err.Error()
	case errors.Is(err, service.ErrOccupied), errors.Is(err, service.ErrDuplicate):
		code = http.StatusConflict
		message = err.Error()
	}
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(code)
	_ = json.NewEncoder(w).Encode(map[string]string{"error": message})
}
func NewHTTP(e ep.Endpoints) http.Handler {
	options := []kithttp.ServerOption{kithttp.ServerErrorEncoder(encodeError)}
	create := kithttp.NewServer(e.Create, decodeCreate, encode, options...)
	get := kithttp.NewServer(e.Get, decodeID, encode, options...)
	check := kithttp.NewServer(e.CheckIn, decodeID, encode, options...)
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path == "/healthz" || r.URL.Path == "/health" {
			if r.Method != http.MethodGet {
				w.WriteHeader(405)
				return
			}
			w.WriteHeader(200)
			if r.URL.Path == "/health" {
				_, _ = io.WriteString(w, os.Getenv("HOTEL_VERSION"))
			}
			return
		}
		if r.URL.Path == "/rooms" {
			if r.Method != http.MethodPost {
				w.Header().Set("Allow", "POST")
				w.WriteHeader(405)
				return
			}
			create.ServeHTTP(w, r)
			return
		}
		if strings.HasPrefix(r.URL.Path, "/rooms/") {
			parts := strings.Split(strings.TrimPrefix(r.URL.Path, "/rooms/"), "/")
			if len(parts) == 1 && parts[0] != "" {
				if r.Method != http.MethodGet {
					w.Header().Set("Allow", "GET")
					w.WriteHeader(405)
					return
				}
				get.ServeHTTP(w, r)
				return
			}
			if len(parts) == 2 && parts[0] != "" && parts[1] == "check-in" {
				if r.Method != http.MethodPost {
					w.Header().Set("Allow", "POST")
					w.WriteHeader(405)
					return
				}
				check.ServeHTTP(w, r)
				return
			}
		}
		http.NotFound(w, r)
	})
}
