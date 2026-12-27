package main

import "fmt"

// sumRecursive возвращает сумму элементов среза.
// Базовый случай: пустой срез, его сумма равна 0.
// Шаг рекурсии: первый элемент плюс сумма оставшейся части numbers[1:].
func sumRecursive(numbers []int) int {
	if len(numbers) == 0 {
		return 0
	}
	return numbers[0] + sumRecursive(numbers[1:])
}

// sumLoop нужна только для проверки результата рекурсивной функции.
func sumLoop(numbers ...int) int {
	sum := 0
	for _, v := range numbers {
		sum += v
	}
	return sum
}

func main() {
	var n int
	fmt.Print("Введите количество элементов N: ")
	if _, err := fmt.Scan(&n); err != nil || n < 0 {
		fmt.Println("Ошибка: N должно быть неотрицательным целым числом")
		return
	}

	numbers := make([]int, n)
	if n > 0 {
		fmt.Printf("Введите %d чисел через пробел: ", n)
	}
	for i := range numbers {
		if _, err := fmt.Scan(&numbers[i]); err != nil {
			fmt.Println("Ошибка: ожидалось целое число")
			return
		}
	}

	fmt.Println("Массив:             ", numbers)
	fmt.Println("Рекурсивная сумма:  ", sumRecursive(numbers))
	fmt.Println("Проверка циклом:    ", sumLoop(numbers...))
}
