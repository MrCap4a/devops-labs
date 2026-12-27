package transport

import (
	"context"
	ep "devops/hotel/endpoint"
	"devops/hotel/pb"
	"devops/hotel/service"
	"errors"
	kitgrpc "github.com/go-kit/kit/transport/grpc"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/status"
)

type grpcServer struct {
	pb.UnimplementedHotelServer
	create, get, check kitgrpc.Handler
}

func grpcError(err error) error {
	if err == nil {
		return nil
	}
	switch {
	case errors.Is(err, service.ErrNotFound):
		return status.Error(codes.NotFound, err.Error())
	case errors.Is(err, service.ErrInvalid):
		return status.Error(codes.InvalidArgument, err.Error())
	case errors.Is(err, service.ErrOccupied):
		return status.Error(codes.FailedPrecondition, err.Error())
	case errors.Is(err, service.ErrDuplicate):
		return status.Error(codes.AlreadyExists, err.Error())
	case errors.Is(err, context.Canceled):
		return status.Error(codes.Canceled, err.Error())
	case errors.Is(err, context.DeadlineExceeded):
		return status.Error(codes.DeadlineExceeded, err.Error())
	default:
		return status.Error(codes.Internal, "internal server error")
	}
}
func NewGRPC(e ep.Endpoints) pb.HotelServer {
	decodeRoom := func(_ context.Context, r interface{}) (interface{}, error) {
		v := r.(*pb.Room)
		return ep.CreateRequest{Room: service.Room{ID: v.Id, HotelName: v.HotelName, RoomNumber: v.RoomNumber,
			PricePerNight: v.PricePerNight, Occupied: v.Occupied, Capacity: int(v.Capacity)}}, nil
	}
	decodeID := func(_ context.Context, r interface{}) (interface{}, error) {
		return ep.IDRequest{ID: r.(*pb.ID).Id}, nil
	}
	return &grpcServer{
		create: kitgrpc.NewServer(e.Create, decodeRoom, func(_ context.Context, r interface{}) (interface{}, error) {
			return &pb.ID{Id: r.(ep.CreateResponse).ID}, nil
		}),
		get: kitgrpc.NewServer(e.Get, decodeID, func(_ context.Context, r interface{}) (interface{}, error) {
			v := r.(service.Room)
			return &pb.Room{Id: v.ID, HotelName: v.HotelName, RoomNumber: v.RoomNumber, PricePerNight: v.PricePerNight,
				Occupied: v.Occupied, Capacity: int32(v.Capacity)}, nil
		}),
		check: kitgrpc.NewServer(e.CheckIn, decodeID, func(_ context.Context, r interface{}) (interface{}, error) {
			return &pb.CheckInResult{Ok: r.(ep.CheckInResponse).OK}, nil
		}),
	}
}
func (s *grpcServer) Create(ctx context.Context, r *pb.Room) (*pb.ID, error) {
	_, v, err := s.create.ServeGRPC(ctx, r)
	if err != nil {
		return nil, grpcError(err)
	}
	return v.(*pb.ID), nil
}
func (s *grpcServer) GetByID(ctx context.Context, r *pb.ID) (*pb.Room, error) {
	_, v, err := s.get.ServeGRPC(ctx, r)
	if err != nil {
		return nil, grpcError(err)
	}
	return v.(*pb.Room), nil
}
func (s *grpcServer) CheckIn(ctx context.Context, r *pb.ID) (*pb.CheckInResult, error) {
	_, v, err := s.check.ServeGRPC(ctx, r)
	if err != nil {
		return nil, grpcError(err)
	}
	return v.(*pb.CheckInResult), nil
}
