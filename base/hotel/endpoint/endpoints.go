package endpoint

import (
	"context"
	"devops/hotel/service"
	kit "github.com/go-kit/kit/endpoint"
)

type Endpoints struct{ Create, Get, CheckIn kit.Endpoint }
type CreateRequest struct{ Room service.Room }
type IDRequest struct{ ID string }
type CreateResponse struct {
	ID string `json:"id"`
}
type CheckInResponse struct {
	OK bool `json:"ok"`
}

func New(s service.Service) Endpoints {
	return Endpoints{
		Create: func(ctx context.Context, request interface{}) (interface{}, error) {
			id, err := s.Create(ctx, request.(CreateRequest).Room)
			if err != nil {
				return nil, err
			}
			return CreateResponse{ID: id}, nil
		},
		Get: func(ctx context.Context, request interface{}) (interface{}, error) {
			return s.GetByID(ctx, request.(IDRequest).ID)
		},
		CheckIn: func(ctx context.Context, request interface{}) (interface{}, error) {
			err := s.CheckIn(ctx, request.(IDRequest).ID)
			if err != nil {
				return nil, err
			}
			return CheckInResponse{OK: true}, nil
		},
	}
}
