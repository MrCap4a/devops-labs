CREATE TABLE rooms (
 id BIGSERIAL PRIMARY KEY,
 hotel_name TEXT NOT NULL,
 room_number TEXT NOT NULL,
 price_per_night DOUBLE PRECISION NOT NULL CHECK (price_per_night >= 0),
 occupied BOOLEAN NOT NULL DEFAULT FALSE,
 capacity INTEGER NOT NULL CHECK (capacity > 0),
 CONSTRAINT rooms_hotel_number_unique UNIQUE (hotel_name, room_number)
);
