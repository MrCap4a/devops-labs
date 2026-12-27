package main

import (
	"context"
	"database/sql"
	ep "devops/hotel/endpoint"
	"devops/hotel/pb"
	"devops/hotel/service"
	"devops/hotel/transport"
	"errors"
	kitgrpc "github.com/go-kit/kit/transport/grpc"
	"google.golang.org/grpc"
	"google.golang.org/grpc/reflection"
	"log"
	"net"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"
)

func main() {
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	db, err := sql.Open("postgres", os.Getenv("DB_DSN"))
	if err != nil {
		log.Fatalf("cannot connect to db: %v", err)
	}
	defer db.Close()
	dbctx, cancelDB := context.WithTimeout(ctx, 3*time.Second)
	err = db.PingContext(dbctx)
	cancelDB()
	if err != nil {
		log.Fatalf("cannot connect to db: %v", err)
	}
	endpoints := ep.New(service.Postgres(db))
	h := &http.Server{Addr: ":8080", Handler: transport.NewHTTP(endpoints), ReadHeaderTimeout: 5 * time.Second, ReadTimeout: 10 * time.Second, WriteTimeout: 10 * time.Second, IdleTimeout: 60 * time.Second}
	listener, err := net.Listen("tcp", ":9090")
	if err != nil {
		log.Fatal(err)
	}
	g := grpc.NewServer(grpc.UnaryInterceptor(kitgrpc.Interceptor))
	pb.RegisterHotelServer(g, transport.NewGRPC(endpoints))
	reflection.Register(g)
	errs := make(chan error, 2)
	go func() { errs <- h.ListenAndServe() }()
	go func() { errs <- g.Serve(listener) }()
	log.Println("HTTP :8080; gRPC :9090")
	select {
	case <-ctx.Done():
	case err = <-errs:
		if !errors.Is(err, http.ErrServerClosed) {
			log.Println(err)
		}
	}
	shutdown, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	if err = h.Shutdown(shutdown); err != nil {
		log.Println(err)
	}
	done := make(chan struct{})
	go func() { g.GracefulStop(); close(done) }()
	select {
	case <-done:
	case <-shutdown.Done():
		g.Stop()
	}
}
