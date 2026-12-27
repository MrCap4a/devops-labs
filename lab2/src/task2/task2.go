package main

import (
	"errors"
	"fmt"
)

// insertAt вставляет value в срез по индексу k.
// Срез передается по указателю, чтобы изменение длины было видно вызывающему коду.
// Допустимые индексы: от 0 (в начало) до len (в конец).
func insertAt(numbers *[]int, k int, value int) error {
	if numbers == nil {
		return errors.New("передан нулевой указатель")
	}
	if k < 0 || k > len(*numbers) {
		return fmt.Errorf("индекс %d вне диапазона [0, %d]", k, len(*numbers))
	}
	*numbers = append(*numbers, 0)         // увеличиваем длину на 1
	copy((*numbers)[k+1:], (*numbers)[k:]) // сдвигаем хвост вправо
	(*numbers)[k] = value
	return nil
}

func readSlice() ([]int, bool) {
	var n int
	fmt.Print("Введите количество элементов N: ")
	if _, err := fmt.Scan(&n); err != nil || n < 0 {
		fmt.Println("Ошибка: N должно быть неотрицательным целым числом")
		return nil, false
	}
	numbers := make([]int, n)
	if n > 0 {
		fmt.Printf("Введите %d чисел через пробел: ", n)
	}
	for i := range numbers {
		if _, err := fmt.Scan(&numbers[i]); err != nil {
			fmt.Println("Ошибка: ожидалось целое число")
			return nil, false
		}
	}
	return numbers, true
}

func main() {
	numbers, ok := readSlice()
	if !ok {
		return
	}

	var k, value int
	fmt.Print("Введите индекс k и вставляемое значение: ")
	if _, err := fmt.Scan(&k, &value); err != nil {
		fmt.Println("Ошибка: ожидались два целых числа")
		return
	}

	fmt.Println("Исходный массив:", numbers)
	if err := insertAt(&numbers, k, value); err != nil {
		fmt.Println("Ошибка:", err)
		return
	}
	fmt.Println("После вставки:  ", numbers)
}
