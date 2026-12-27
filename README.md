# DevOps — лабораторные работы

Исходный код и отчёты по работам 1–11. В каждой папке находится окончательный отчёт `report.pdf` и файлы соответствующей работы. Для 8–10 использованы более новые версии PDF от 17.12.2026; старые Typst-черновики не включены.

| Работа | Тема | Исходники |
| --- | --- | --- |
| [1](lab1/report.pdf) | Основные конструкции Go | `lab1/src/task1`–`task3` |
| [2](lab2/report.pdf) | Функции и указатели | `lab2/src/task1`–`task3` |
| [3](lab3/report.pdf) | Структуры, интерфейсы и модули | `lab3/src` |
| [4](lab4/report.pdf) | Горутины и потоки | `lab4/src`, `lab4/run.ps1` |
| [5](lab5/report.pdf) | Git и Linux | `lab5/setup.sh`, `lab5/linux`, `lab5/git` (файлы примера, без вложенного `.git`) |
| [6](lab6/report.pdf) | Микросервис на Go | `lab6/src` |
| [7](lab7/report.pdf) | CI/CD | `lab7/src` (включая учебные workflow-файлы) |
| [8](lab8/report.pdf) | Основы Docker | `lab8/demo.sh`, `lab8/html`, `base/hotel` |
| [9](lab9/report.pdf) | Docker-образы | `lab9` (Go, Dockerfile, тесты) |
| [10](lab10/report.pdf) | Docker Compose | `lab10/src` (Go, Compose, SQL-миграции) |
| [11](lab11/report.pdf) | Kubernetes | `lab11` (манифесты, демонстрация, Go-сервис) |

## Запуск

- 1–2: `go run ./src/task1/task1.go` из папки `lab1` или `lab2`, заменяя номер задания.
- 3–4: из `labN/src` выполнить `go run ./task1` или `go run ./task2`; `go test ./...` для тестов.
- 5: Bash/WSL, `bash setup.sh` (создаёт учебный репозиторий в отдельной домашней папке; запускать только в учебной среде).
- 6–7: из `labN/src` — `go test ./...`, `go run .`; инструкции по API и CI в файлах работы.
- 8–11: инструкции в `lab8/README.md`, `lab9/README.md`, `lab10/src/README.md`, `lab11/README.md`. Для Docker и Kubernetes использовать учебное окружение, не production.

Workflow-файлы из работы 7 находятся внутри её исходников, поэтому при публикации этого общего репозитория не запускаются автоматически. Реальные пароли и токены не требуются для хранения кода: `.env.example` содержит только учебные значения, реальные `.env` исключены.

Для сохранённых Typst-исходников отчётов 4–7 и 11: `typst compile --root . labN/report.typ labN/report.pdf`. Работы 1–3 используют локальный пакет modern-g7-32:0.2.0; его шаблон включён в `template` (GPL-3.0-only, `template/LICENSE`).
