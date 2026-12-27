package main

import (
	"fmt"

	"lab3/collections"
)

// describe принимает любую коллекцию, реализующую интерфейс Collection.
func describe(name string, c collections.Collection) {
	fmt.Printf("%s: %v | размер: %d | пуст: %t\n",
		name, c, c.Len(), c.IsEmpty())
}

func main() {
	s := &collections.Stack{}
	describe("Стек", s)

	for _, v := range []int{12, 5, 40, 7} {
		s.Push(v)
		fmt.Printf("%-8s -> %v\n", fmt.Sprintf("Push(%d)", v), s)
	}

	if v, err := s.Peek(); err == nil {
		fmt.Println("Peek()   ->", v, "(элемент остается в стеке)")
	}

	for i := 0; i < 2; i++ {
		v, _ := s.Pop()
		fmt.Printf("Pop()    -> %d, стек: %v\n", v, s)
	}

	s.Push(99)
	fmt.Println("Push(99) ->", s)
	describe("Стек", s)

	for !s.IsEmpty() {
		v, _ := s.Pop()
		fmt.Printf("Pop()    -> %d, стек: %v\n", v, s)
	}

	if _, err := s.Pop(); err != nil {
		fmt.Println("Pop()    -> ошибка:", err)
	}
	if _, err := s.Peek(); err != nil {
		fmt.Println("Peek()   -> ошибка:", err)
	}
}
