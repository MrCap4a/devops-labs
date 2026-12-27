package service

import (
	"context"
	"errors"
	"fmt"
	"math"
	"strings"
	"sync"
)

var (
	ErrNotFound  = errors.New("room not found")
	ErrOccupied  = errors.New("room is occupied")
	ErrInvalid   = errors.New("invalid room")
	ErrDuplicate = errors.New("room already exists")
)

type Room struct {
	ID            string  `json:"id"`
	HotelName     string  `json:"hotel_name"`
	RoomNumber    string  `json:"room_number"`
	PricePerNight float64 `json:"price_per_night"`
	Occupied      bool    `json:"occupied"`
	Capacity      int     `json:"capacity"`
}
type Service interface {
	Create(context.Context, Room) (string, error)
	GetByID(context.Context, string) (Room, error)
	CheckIn(context.Context, string) error
}
type memory struct {
	mu       sync.RWMutex
	rooms    map[string]Room
	sequence uint64
}

func New() Service { return &memory{rooms: make(map[string]Room)} }

func (s *memory) Create(ctx context.Context, room Room) (string, error) {
	if err := ctx.Err(); err != nil {
		return "", err
	}
	if strings.TrimSpace(room.HotelName) == "" || strings.TrimSpace(room.RoomNumber) == "" ||
		room.PricePerNight < 0 || math.IsNaN(room.PricePerNight) || math.IsInf(room.PricePerNight, 0) || room.Capacity < 1 || room.Capacity > 2147483647 {
		return "", ErrInvalid
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	for _, r := range s.rooms {
		if r.HotelName == room.HotelName && r.RoomNumber == room.RoomNumber {
			return "", ErrDuplicate
		}
	}
	s.sequence++
	room.ID = fmt.Sprint(s.sequence)
	s.rooms[room.ID] = room
	return room.ID, nil
}
func (s *memory) GetByID(ctx context.Context, id string) (Room, error) {
	if err := ctx.Err(); err != nil {
		return Room{}, err
	}
	s.mu.RLock()
	defer s.mu.RUnlock()
	room, ok := s.rooms[id]
	if !ok {
		return Room{}, ErrNotFound
	}
	return room, nil
}
func (s *memory) CheckIn(ctx context.Context, id string) error {
	if err := ctx.Err(); err != nil {
		return err
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	room, ok := s.rooms[id]
	if !ok {
		return ErrNotFound
	}
	if room.Occupied {
		return ErrOccupied
	}
	room.Occupied = true
	s.rooms[id] = room
	return nil
}
