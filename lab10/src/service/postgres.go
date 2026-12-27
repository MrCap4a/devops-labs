package service

import (
	"context"
	"database/sql"
	"errors"
	"github.com/lib/pq"
	"math"
	"strconv"
	"strings"
)

// Postgres returns the same contract as the in-memory service from lab 6.
func Postgres(db *sql.DB) Service { return &postgres{db: db} }

type postgres struct{ db *sql.DB }

func (p *postgres) Create(ctx context.Context, r Room) (string, error) {
	if strings.TrimSpace(r.HotelName) == "" || strings.TrimSpace(r.RoomNumber) == "" || r.Capacity < 1 || r.Capacity > 2147483647 || r.PricePerNight < 0 || math.IsNaN(r.PricePerNight) || math.IsInf(r.PricePerNight, 0) {
		return "", ErrInvalid
	}
	var id int64
	err := p.db.QueryRowContext(ctx, `INSERT INTO rooms(hotel_name,room_number,price_per_night,capacity) VALUES($1,$2,$3,$4) RETURNING id`, r.HotelName, r.RoomNumber, r.PricePerNight, r.Capacity).Scan(&id)
	var e *pq.Error
	if errors.As(err, &e) && e.Code == "23505" {
		return "", ErrDuplicate
	}
	if err != nil {
		return "", err
	}
	return strconv.FormatInt(id, 10), nil
}
func (p *postgres) GetByID(ctx context.Context, id string) (Room, error) {
	n, err := strconv.ParseInt(id, 10, 64)
	if err != nil || n < 1 {
		return Room{}, ErrNotFound
	}
	r := Room{ID: id}
	err = p.db.QueryRowContext(ctx, `SELECT hotel_name,room_number,price_per_night,occupied,capacity FROM rooms WHERE id=$1`, n).Scan(&r.HotelName, &r.RoomNumber, &r.PricePerNight, &r.Occupied, &r.Capacity)
	if errors.Is(err, sql.ErrNoRows) {
		return Room{}, ErrNotFound
	}
	r.ID = strconv.FormatInt(n, 10)
	return r, err
}
func (p *postgres) CheckIn(ctx context.Context, id string) error {
	n, err := strconv.ParseInt(id, 10, 64)
	if err != nil || n < 1 {
		return ErrNotFound
	}
	result, err := p.db.ExecContext(ctx, `UPDATE rooms SET occupied=TRUE WHERE id=$1 AND NOT occupied`, n)
	if err != nil {
		return err
	}
	count, err := result.RowsAffected()
	if err != nil || count > 0 {
		return err
	}
	_, err = p.GetByID(ctx, id)
	if err != nil {
		return err
	}
	return ErrOccupied
}
