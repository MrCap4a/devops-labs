package collections

import "fmt"

// Stack - стек (LIFO) на срезе. Вершина стека - последний элемент среза.
type Stack struct {
	items []int
}

// Push кладет элемент на вершину стека.
func (s *Stack) Push(value int) {
	s.items = append(s.items, value)
}

// Pop снимает элемент с вершины стека.
func (s *Stack) Pop() (int, error) {
	if len(s.items) == 0 {
		return 0, ErrEmpty
	}
	last := len(s.items) - 1
	value := s.items[last]
	s.items = s.items[:last]
	return value, nil
}

// Peek возвращает элемент на вершине стека, не снимая его.
func (s *Stack) Peek() (int, error) {
	if len(s.items) == 0 {
		return 0, ErrEmpty
	}
	return s.items[len(s.items)-1], nil
}

// Len возвращает количество элементов в стеке.
func (s *Stack) Len() int { return len(s.items) }

// IsEmpty сообщает, пуст ли стек.
func (s *Stack) IsEmpty() bool { return len(s.items) == 0 }

// String формирует строку вида "[1 2 3]" от дна к вершине стека.
func (s *Stack) String() string {
	return fmt.Sprint(s.items)
}
