package main

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	kit "github.com/go-kit/kit/endpoint"
	kithttp "github.com/go-kit/kit/transport/http"
	"log"
	"net/http"
	"strings"
	"sync"
	"time"
)

type OrderItem struct {
	ProductCode string  `json:"product_code"`
	Name        string  `json:"name"`
	UnitPrice   float32 `json:"unit_price"`
	Quantity    int32   `json:"quantity"`
}
type Order struct {
	CreatedOn    int64       `json:"created_on,omitempty"`
	RestaurantID string      `json:"restaurant_id"`
	OrderItems   []OrderItem `json:"order_items,omitempty"`
	ID           string `json:"id"`
	CustomerID   string `json:"customer_id"`
	Status       string `json:"status"`
}
type Service interface {
	Create(context.Context, Order) (string, error)
	GetByID(context.Context, string) (Order, error)
	ChangeStatus(context.Context, string, string) error
}
type memory struct {
	mu    sync.RWMutex
	items map[string]Order
	seq   int
}

func (s *memory) Create(_ context.Context, o Order) (string, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.seq++
	o.CreatedOn = time.Now().Unix()
	o.ID = fmt.Sprint(s.seq)
	s.items[o.ID] = o
	return o.ID, nil
}
func (s *memory) GetByID(_ context.Context, id string) (Order, error) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	o, ok := s.items[id]
	if !ok {
		return Order{}, errors.New("order not found")
	}
	return o, nil
}
func (s *memory) ChangeStatus(_ context.Context, id, status string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	o, ok := s.items[id]
	if !ok {
		return errors.New("order not found")
	}
	o.Status = status
	s.items[id] = o
	return nil
}

type request struct {
	ID, Status string
	Order      Order
}

func main() {
	var s Service = &memory{items: map[string]Order{}}
	create := kit.Endpoint(func(ctx context.Context, r interface{}) (interface{}, error) {
		id, err := s.Create(ctx, r.(request).Order)
		return map[string]string{"id": id}, err
	})
	get := kit.Endpoint(func(ctx context.Context, r interface{}) (interface{}, error) { return s.GetByID(ctx, r.(request).ID) })
	update := kit.Endpoint(func(ctx context.Context, r interface{}) (interface{}, error) {
		v := r.(request)
		err := s.ChangeStatus(ctx, v.ID, v.Status)
		return map[string]bool{"ok": err == nil}, err
	})
	decode := func(_ context.Context, r *http.Request) (interface{}, error) {
		v := request{}
		parts := strings.Split(strings.Trim(r.URL.Path, "/"), "/")
		if len(parts) > 1 {
			v.ID = parts[1]
		}
		if r.Method == "POST" {
			if err := json.NewDecoder(r.Body).Decode(&v.Order); err != nil {
				return nil, err
			}
		}
		if r.Method == "PATCH" {
			var body struct {
				Status string `json:"status"`
			}
			if err := json.NewDecoder(r.Body).Decode(&body); err != nil {
				return nil, err
			}
			v.Status = body.Status
		}
		return v, nil
	}
	encode := func(_ context.Context, w http.ResponseWriter, r interface{}) error {
		w.Header().Set("Content-Type", "application/json")
		return json.NewEncoder(w).Encode(r)
	}
	handler := http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		var endpoint kit.Endpoint
		switch {
		case r.Method == "POST" && r.URL.Path == "/orders":
			endpoint = create
		case r.Method == "GET" && strings.HasPrefix(r.URL.Path, "/orders/"):
			endpoint = get
		case r.Method == "PATCH" && strings.HasSuffix(r.URL.Path, "/status"):
			endpoint = update
		default:
			http.NotFound(w, r)
			return
		}
		kithttp.NewServer(endpoint, decode, encode).ServeHTTP(w, r)
	})
	server := &http.Server{Addr: ":8080", Handler: handler, ReadHeaderTimeout: 5 * time.Second}
	log.Fatal(server.ListenAndServe())
}
