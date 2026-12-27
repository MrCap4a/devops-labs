#!/bin/bash

# Каталоги и файл с командами
mkdir -p ~/devops/lab5/linux ~/devops/lab5/git
cd ~/devops/lab5/linux
pwd
ls -la
echo "Linux: основные команды" > commands.txt
echo "pwd — текущий каталог" >> commands.txt
echo "ls — список файлов" >> commands.txt
echo "cd — переход в другой каталог" >> commands.txt
echo "mkdir — создание каталога" >> commands.txt
echo "cat — просмотр файла" >> commands.txt
echo "chmod — изменение прав" >> commands.txt
echo "find — поиск файлов" >> commands.txt
echo "grep — поиск текста" >> commands.txt
cat commands.txt

# Простой скрипт с информацией о системе
cat > info.sh <<'EOF'
#!/bin/bash
echo "Пользователь: $(whoami)"
echo "Дата и время: $(date)"
echo "Имя компьютера: $(hostname)"
echo "Свободное место на диске:"
df -h .
EOF
chmod +x info.sh
./info.sh

# Поиск
find ~/devops -name '*.txt'
grep -r 'Linux' ~/devops --include='*.txt'

# Репозиторий и первый коммит
cd ~/devops/lab5/git
git init -b main
git config user.name "Шевченко Денис Александрович"
git config user.email "2212denis@gmail.com"
echo "Лабораторная работа 5. Основы Linux и Git." > README.md
git add README.md
git commit -m "Initial laboratory description"

# Ветка с командами
git switch -c feature/commands
cp ../linux/commands.txt linux-commands.md
git add linux-commands.md
git commit -m "Add Linux commands"
git switch main
git merge --no-ff feature/commands -m "Merge commands"

# Игнорирование временных файлов
echo '*.log' > .gitignore
echo '*.tmp' >> .gitignore
echo '.venv/' >> .gitignore
mkdir -p .venv
touch sample.log sample.tmp .venv/example
git check-ignore sample.log sample.tmp .venv/example
git add .gitignore
git commit -m "Ignore temporary files"

# Разные изменения одной строки в двух ветках
echo "Original description" > conflict.txt
git add conflict.txt
git commit -m "Add conflict example"
git switch -c feature/conflict
echo "Description from feature" > conflict.txt
git commit -am "Change description in feature"
git switch main
echo "Description from main" > conflict.txt
git commit -am "Change description in main"
git merge feature/conflict
cat conflict.txt

# Разрешение конфликта
echo "Description combines main and feature" > conflict.txt
git add conflict.txt
git commit -m "Resolve description conflict"
git log --oneline --graph --all
git status --short
