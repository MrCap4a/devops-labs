package main

import (
	"fmt"
	"sync"
)

func main() {
	var wg sync.WaitGroup
	wg.Add(2)
	go func() {
		defer wg.Done()
		for i := 1; i <= 10; i++ {
			fmt.Printf("Квадрат %d = %d\n", i, i*i)
		}
	}()
	go func() {
		defer wg.Done()
		for i := 1; i <= 10; i++ {
			fmt.Printf("Куб %d = %d\n", i, i*i*i)
		}
	}()
	wg.Wait()
}
