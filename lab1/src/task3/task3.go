package main

import "fmt"

// maxOddIndex возвращает индекс наибольшего нечетного элемента
// (первого вхождения) или -1, если нечетных элементов нет.
func maxOddIndex(numbers []int) int {
	idx := -1
	for i, v := range numbers {
		if v%2 != 0 && (idx == -1 || v > numbers[idx]) {
			idx = i
		}
	}
	return idx
}

// shiftLeft выполняет один циклический сдвиг среза влево на месте.
func shiftLeft(part []int) {
	if len(part) < 2 {
		return
	}
	first := part[0]
	copy(part, part[1:])
	part[len(part)-1] = first
}

// shiftRight выполняет один циклический сдвиг среза вправо на месте.
func shiftRight(part []int) {
	if len(part) < 2 {
		return
	}
	last := part[len(part)-1]
	copy(part[1:], part[:len(part)-1])
	part[0] = last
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
	fmt.Println("Исходный массив:    ", numbers)

	idx := maxOddIndex(numbers)
	if idx == -1 {
		fmt.Println("Нечетных элементов в массиве нет, сдвиги не выполняются")
		return
	}
	fmt.Printf("Наибольший нечетный: %d (индекс %d)\n", numbers[idx], idx)

	// Срезы ссылаются на тот же базовый массив, поэтому сдвиги
	// изменяют исходный массив numbers, а максимум остается на месте.
	right := numbers[idx+1:]
	left := numbers[:idx]

	for k := 0; k < 3; k++ {
		shiftLeft(right)
	}
	fmt.Println("После сдвига справа:", numbers)

	shiftRight(left)
	fmt.Println("Итоговый массив:    ", numbers)
}
