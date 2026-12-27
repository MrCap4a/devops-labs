package transport

import (
	"context"
	"encoding/json"
	"net"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	ep "devops/hotel/endpoint"
	"devops/hotel/pb"
	"devops/hotel/service"
	"google.golang.org/grpc"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/credentials/insecure"
	"google.golang.org/grpc/status"
	"google.golang.org/grpc/test/bufconn"
)

func TestHTTPAndGRPCShareState(t *testing.T) {
	endpoints := ep.New(service.New())
	httpHandler := NewHTTP(endpoints)
	listener := bufconn.Listen(1024 * 1024)
	server := grpc.NewServer()
	pb.RegisterHotelServer(server, NewGRPC(endpoints))
	go func() { _ = server.Serve(listener) }()
	defer server.Stop()
	defer listener.Close()
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	conn, err := grpc.DialContext(ctx, "bufnet",
		grpc.WithContextDialer(func(ctx context.Context, _ string) (net.Conn, error) { return listener.DialContext(ctx) }),
		grpc.WithTransportCredentials(insecure.NewCredentials()), grpc.WithBlock())
	if err != nil {
		t.Fatal(err)
	}
	defer conn.Close()
	client := pb.NewHotelClient(conn)

	w := httptest.NewRecorder()
	httpHandler.ServeHTTP(w, httptest.NewRequest("POST", "/rooms", strings.NewReader(`{"hotel_name":"Kavkaz","room_number":"201","price_per_night":3500,"capacity":2}`)))
	if w.Code != 201 {
		t.Fatal(w.Code, w.Body.String())
	}
	var created ep.CreateResponse
	if err = json.Unmarshal(w.Body.Bytes(), &created); err != nil {
		t.Fatal(err)
	}
	t.Logf("HTTP Create: status=%d id=%s", w.Code, created.ID)
	room, err := client.GetByID(ctx, &pb.ID{Id: created.ID})
	if err != nil || room.HotelName != "Kavkaz" || room.Occupied {
		t.Fatal(room, err)
	}
	t.Logf("gRPC GetByID: hotel=%s occupied=%t", room.HotelName, room.Occupied)
	if _, err = client.CheckIn(ctx, &pb.ID{Id: created.ID}); err != nil {
		t.Fatal(err)
	}
	w = httptest.NewRecorder()
	httpHandler.ServeHTTP(w, httptest.NewRequest("GET", "/rooms/"+created.ID, nil))
	var got service.Room
	if err = json.Unmarshal(w.Body.Bytes(), &got); err != nil || !got.Occupied {
		t.Fatal(got, err)
	}
	t.Logf("HTTP Get after gRPC CheckIn: occupied=%t", got.Occupied)
	if _, err = client.CheckIn(ctx, &pb.ID{Id: created.ID}); status.Code(err) != codes.FailedPrecondition {
		t.Fatal(err)
	}
	if _, err = client.GetByID(ctx, &pb.ID{Id: "missing"}); status.Code(err) != codes.NotFound {
		t.Fatal(err)
	}
	second, err := client.Create(ctx, &pb.Room{HotelName: "Mashuk", RoomNumber: "101", PricePerNight: 2900, Capacity: 1})
	if err != nil {
		t.Fatal(err)
	}
	if _, err = client.CheckIn(ctx, second); err != nil {
		t.Fatal(err)
	}
	t.Logf("gRPC Create + CheckIn: id=%s", second.Id)
}
