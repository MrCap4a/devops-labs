package main

import "fmt"

// zeroOddIndexes заменяет на ноль каждый элемент с нечетным индексом.
// Индексация в Go начинается с 0, поэтому обнуляются элементы 1, 3, 5, ...
func zeroOddIndexes(numbers []int) {
	for i := 1; i < len(numbers); i += 2 {
		numbers[i] = 0
	}
}

func main() {
	var n int
	fmt.Print("Введите количество элементов N: ")
	if _, err := fmt.Scan(&n); err != nil || n <= 0 {
		fmt.Println("Ошибка: N должно быть положительным целым числом")
		return
	}

	numbers := make([]int, n)
	fmt.Printf("Введите %d чисел через пробел: ", n)
	for i := range numbers {
		if _, err := fmt.Scan(&numbers[i]); err != nil {
			fmt.Println("Ошибка: ожидалось целое число")
			return
		}
	}

	fmt.Println("Исходный массив:  ", numbers)
	zeroOddIndexes(numbers)
	fmt.Println("Итоговый массив:  ", numbers)
}
