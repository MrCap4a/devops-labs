package main

import (
	"bufio"
	"fmt"
	"os"
)

type result struct{ value, square, cube int }

func calculate(in <-chan int, out chan<- result) {
	defer close(out)
	for n := range in {
		out <- result{n, n * n, n * n * n}
	}
}

func main() {
	reader := bufio.NewReader(os.Stdin)
	values := make([]int, 10)
	fmt.Println("Введите 10 целых чисел от -1000000 до 1000000:")
	for i := range values {
		if _, err := fmt.Fscan(reader, &values[i]); err != nil {
			fmt.Fprintln(os.Stderr, "Ошибка ввода:", err)
			os.Exit(1)
		}
		if values[i] < -1000000 || values[i] > 1000000 {
			fmt.Fprintln(os.Stderr, "Число выходит за допустимый диапазон")
			os.Exit(1)
		}
	}
	numbers := make(chan int)
	results := make(chan result)
	go calculate(numbers, results)
	go func() {
		defer close(numbers)
		for _, n := range values {
			numbers <- n
		}
	}()
	for r := range results {
		fmt.Printf("n=%d квадрат=%d куб=%d\n", r.value, r.square, r.cube)
	}
}
