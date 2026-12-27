package main

import (
	"errors"
	"fmt"
)

// deleteAt удаляет элемент среза по индексу k и возвращает удаленное значение.
// Срез передается по указателю, чтобы уменьшение длины было видно вызывающему коду.
// Допустимые индексы: от 0 до len-1.
func deleteAt(numbers *[]int, k int) (int, error) {
	if numbers == nil {
		return 0, errors.New("передан нулевой указатель")
	}
	if k < 0 || k >= len(*numbers) {
		return 0, fmt.Errorf("индекс %d вне диапазона [0, %d]",
			k, len(*numbers)-1)
	}
	removed := (*numbers)[k]
	*numbers = append((*numbers)[:k], (*numbers)[k+1:]...)
	return removed, nil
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

	var k int
	fmt.Print("Введите индекс k удаляемого элемента: ")
	if _, err := fmt.Scan(&k); err != nil {
		fmt.Println("Ошибка: ожидалось целое число")
		return
	}

	fmt.Println("Исходный массив:", numbers)
	removed, err := deleteAt(&numbers, k)
	if err != nil {
		fmt.Println("Ошибка:", err)
		return
	}
	fmt.Println("Удален элемент: ", removed)
	fmt.Println("После удаления: ", numbers)
}
