package main

import "testing"

func TestCalculate(t *testing.T) {
	in, out := make(chan int), make(chan result)
	go calculate(in, out)
	go func() {
		defer close(in)
		for _, n := range []int{-2, 0, 3} {
			in <- n
		}
	}()
	want := []result{{-2, 4, -8}, {0, 0, 0}, {3, 9, 27}}
	i := 0
	for got := range out {
		if i >= len(want) || got != want[i] {
			t.Fatalf("unexpected result: %+v", got)
		}
		i++
	}
	if i != len(want) {
		t.Fatalf("got %d results", i)
	}
}
