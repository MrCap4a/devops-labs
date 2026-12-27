package main

import "fmt"

// columnSums возвращает срез, в котором j-й элемент равен сумме j-го столбца.
func columnSums(matrix [][]int, m, n int) []int {
	sums := make([]int, n)
	for j := 0; j < n; j++ {
		for i := 0; i < m; i++ {
			sums[j] += matrix[i][j]
		}
	}
	return sums
}

func main() {
	var m, n int
	fmt.Print("Введите размеры матрицы M и N: ")
	if _, err := fmt.Scan(&m, &n); err != nil || m <= 0 || n <= 0 {
		fmt.Println("Ошибка: M и N должны быть положительными целыми числами")
		return
	}

	matrix := make([][]int, m)
	for i := 0; i < m; i++ {
		matrix[i] = make([]int, n)
		fmt.Printf("Введите строку %d: ", i+1)
		for j := 0; j < n; j++ {
			if _, err := fmt.Scan(&matrix[i][j]); err != nil {
				fmt.Println("Ошибка: ожидалось целое число")
				return
			}
		}
	}

	fmt.Println("Матрица:")
	for _, row := range matrix {
		for _, v := range row {
			fmt.Printf("%6d", v)
		}
		fmt.Println()
	}

	sums := columnSums(matrix, m, n)
	fmt.Println("Суммы по столбцам:")
	for j, s := range sums {
		fmt.Printf("  Столбец %d: %d\n", j+1, s)
	}
}
