package collections

import (
	"fmt"
	"strings"
)

// node - элемент односвязного списка. Поле next является указателем,
// так как структура не может содержать поле собственного типа.
type node struct {
	value int
	next  *node
}

// Queue - очередь (FIFO) на односвязном списке.
// head указывает на первый элемент (его забирают), tail - на последний (за ним добавляют).
type Queue struct {
	head *node
	tail *node
	size int
}

// Enqueue добавляет элемент в конец очереди.
func (q *Queue) Enqueue(value int) {
	n := &node{value: value}
	if q.tail == nil {
		q.head = n
	} else {
		q.tail.next = n
	}
	q.tail = n
	q.size++
}

// Dequeue извлекает элемент из начала очереди.
func (q *Queue) Dequeue() (int, error) {
	if q.head == nil {
		return 0, ErrEmpty
	}
	value := q.head.value
	q.head = q.head.next
	if q.head == nil {
		q.tail = nil
	}
	q.size--
	return value, nil
}

// Peek возвращает следующий элемент очереди, не извлекая его.
func (q *Queue) Peek() (int, error) {
	if q.head == nil {
		return 0, ErrEmpty
	}
	return q.head.value, nil
}

// Len возвращает количество элементов в очереди.
func (q *Queue) Len() int { return q.size }

// IsEmpty сообщает, пуста ли очередь.
func (q *Queue) IsEmpty() bool { return q.size == 0 }

// String формирует строку вида "[1 2 3]" от начала к концу очереди.
func (q *Queue) String() string {
	parts := make([]string, 0, q.size)
	for n := q.head; n != nil; n = n.next {
		parts = append(parts, fmt.Sprint(n.value))
	}
	return "[" + strings.Join(parts, " ") + "]"
}
