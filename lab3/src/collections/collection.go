// Package collections содержит реализации очереди и стека целых чисел.
package collections

import "errors"

// ErrEmpty возвращается при попытке взять или просмотреть элемент пустой коллекции.
var ErrEmpty = errors.New("коллекция пуста")

// Collection описывает общее поведение очереди и стека.
// Queue и Stack реализуют его неявно: достаточно иметь методы Len и IsEmpty.
type Collection interface {
	Len() int
	IsEmpty() bool
}
