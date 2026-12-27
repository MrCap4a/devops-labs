package service

import (
	"context"
	"errors"
	"sync"
	"sync/atomic"
	"testing"
)

func sample() Room {
	return Room{HotelName: "Кавказ", RoomNumber: "201", PricePerNight: 3500, Capacity: 2}
}
func TestRoomLifecycle(t *testing.T) {
	s := New()
	ctx := context.Background()
	id, err := s.Create(ctx, sample())
	if err != nil {
		t.Fatal(err)
	}
	r, err := s.GetByID(ctx, id)
	if err != nil || r.Occupied {
		t.Fatal(r, err)
	}
	if err = s.CheckIn(ctx, id); err != nil {
		t.Fatal(err)
	}
	r, err = s.GetByID(ctx, id)
	if err != nil || !r.Occupied {
		t.Fatal(r, err)
	}
	if !errors.Is(s.CheckIn(ctx, id), ErrOccupied) {
		t.Fatal("second check-in must fail")
	}
	if _, err = s.GetByID(ctx, "missing"); !errors.Is(err, ErrNotFound) {
		t.Fatal(err)
	}
	if _, err = s.Create(ctx, sample()); !errors.Is(err, ErrDuplicate) {
		t.Fatal(err)
	}
}
func TestInvalidRoom(t *testing.T) {
	s := New()
	if _, err := s.Create(context.Background(), Room{}); !errors.Is(err, ErrInvalid) {
		t.Fatal(err)
	}
}
func TestConcurrentCheckIn(t *testing.T) {
	s := New()
	ctx := context.Background()
	id, err := s.Create(ctx, sample())
	if err != nil {
		t.Fatal(err)
	}
	var wg sync.WaitGroup
	var ok atomic.Int32
	for i := 0; i < 20; i++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			if s.CheckIn(ctx, id) == nil {
				ok.Add(1)
			}
		}()
	}
	wg.Wait()
	if ok.Load() != 1 {
		t.Fatalf("successful check-ins: %d", ok.Load())
	}
}
