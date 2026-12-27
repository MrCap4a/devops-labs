package main

import (
	"fmt"

	"lab3/collections"
)

// describe принимает любую коллекцию, реализующую интерфейс Collection.
func describe(name string, c collections.Collection) {
	fmt.Printf("%s: %v | размер: %d | пуста: %t\n",
		name, c, c.Len(), c.IsEmpty())
}

func main() {
	q := &collections.Queue{}
	describe("Очередь", q)

	for _, v := range []int{12, 5, 40, 7} {
		q.Enqueue(v)
		fmt.Printf("%-11s -> %v\n", fmt.Sprintf("Enqueue(%d)", v), q)
	}

	if v, err := q.Peek(); err == nil {
		fmt.Println("Peek()      ->", v, "(элемент остается в очереди)")
	}

	for i := 0; i < 2; i++ {
		v, _ := q.Dequeue()
		fmt.Printf("Dequeue()   -> %d, очередь: %v\n", v, q)
	}

	q.Enqueue(99)
	fmt.Println("Enqueue(99) ->", q)
	describe("Очередь", q)

	for !q.IsEmpty() {
		v, _ := q.Dequeue()
		fmt.Printf("Dequeue()   -> %d, очередь: %v\n", v, q)
	}

	if _, err := q.Dequeue(); err != nil {
		fmt.Println("Dequeue()   -> ошибка:", err)
	}
	if _, err := q.Peek(); err != nil {
		fmt.Println("Peek()      -> ошибка:", err)
	}
}
