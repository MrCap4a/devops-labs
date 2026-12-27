#import "../template/src/export.typ": gost

#set page(
  paper: "a4",
  margin: (top: 2cm, bottom: 2cm, left: 3cm, right: 1.5cm)
)

#set text(
  font: ("Times New Roman", "Liberation Serif"),
  size: 14pt
)

#show raw: set text(font: ("JetBrainsMono NF", "JetBrains Mono", "Menlo"), size: 10pt)
#show raw.where(block: true): it => block(
  width: 100%,
  breakable: false,
  fill: luma(248),
  stroke: 0.5pt + luma(180),
  inset: 10pt,
  radius: 3pt,
  it,
)

#align(center)[
  Министерство науки и высшего образования Российской Федерации
  Федеральное государственное автономное образовательное учреждение
  высшего образования \
  «СЕВЕРО-КАВКАЗСКИЙ ФЕДЕРАЛЬНЫЙ УНИВЕРСИТЕТ»
]

#v(1.2cm)

#align(center)[
  Департамент цифровых, робототехнических
  систем и электроники \
  Институт перспективной инженерии
]

#v(2cm)

#align(center)[
  *ОТЧЕТ* \
  *ПО ЛАБОРАТОРНОЙ РАБОТЕ №5* \
  *дисциплины «Контейнерные технологии и DevOps»* \
  *Тема: Git и основы Linux* \
]

#v(2cm)

#show grid: set text(size: 12pt)
#grid(
  columns: (1fr, 1fr),

  align(left)[],

  align(left)[
    Выполнил: \
    Шевченко Денис Александрович \
    4 курс, группа ПИЖ-б-о-23-2 \
    09.03.04 «Программная инженерия», \
    очная форма обучения \

    #v(0.5em)
    #line(length: 100%)
    #v(-0.7em)
    #align(center)[(подпись)]

    Работу проверил: \
    Потапов Иван Романович

    #v(0.5em)
    #line(length: 100%)
    #v(-0.7em)
    #align(center)[(подпись)]
  ]
)


#v(2cm)

#align(left)[
  Отчет защищен с оценкой #box(width: 3cm, height: 1em, stroke: (bottom: 0.5pt))[]
  Дата защиты #box(width: 3cm, height: 1em, stroke: (bottom: 0.5pt))[]
]

#align(center)[
  \
  Ставрополь, 2026 г.
]

#pagebreak()

#show: gost.with(
  hide-title: true,
  add-pagebreaks: false,
  city: "Ставрополь",
  year: 2026,
)

= Цель работы

Познакомиться с основными командами Linux и научиться работать с Git: создавать коммиты, ветки и разрешать конфликты.

= Ход работы

== Работа с каталогами

Для работы используются два каталога: `linux` для файлов и `git` для репозитория.

```sh
mkdir -p ~/devops/lab5/linux ~/devops/lab5/git
cd ~/devops/lab5/linux
pwd
ls -la
```

`mkdir` создаёт каталоги, `cd` открывает нужный каталог, `pwd` показывает его путь, а `ls` выводит список файлов.

== Файл со списком команд

В файл `commands.txt` записываются команды с пояснениями:

```sh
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
```

Знак `>` записывает текст в файл, а `>>` добавляет новую строку. Команда `cat` показывает содержимое файла.

== Скрипт с информацией о системе

Файл `info.sh` содержит следующие команды:

```sh
#!/bin/bash
echo "Пользователь: $(whoami)"
echo "Дата и время: $(date)"
echo "Имя компьютера: $(hostname)"
echo "Свободное место на диске:"
df -h .
```

`whoami` выводит имя пользователя, `date` — дату и время, `hostname` — имя компьютера, `df -h` — информацию о свободном месте. Конструкция `$(команда)` подставляет результат команды в строку.

Для запуска скрипту задаётся право выполнения:

```sh
chmod +x info.sh
./info.sh
```

== Поиск файлов и текста

```sh
find ~/devops -name '*.txt'
grep -r 'Linux' ~/devops --include='*.txt'
```

`find` ищет файлы с расширением `.txt`. `grep` ищет слово Linux внутри этих файлов. Флаг `-r` включает поиск во вложенных каталогах.

== Создание репозитория

```sh
cd ~/devops/lab5/git
git init -b main
git config user.name "Шевченко Денис Александрович"
git config user.email "2212denis@gmail.com"
echo "Лабораторная работа 5. Основы Linux и Git." > README.md
git add README.md
git commit -m "Initial laboratory description"
```

`git init` создаёт репозиторий. `git add` выбирает файлы для сохранения, а `git commit` сохраняет изменения в истории.

== Ветка и слияние

```sh
git switch -c feature/commands
cp ../linux/commands.txt linux-commands.md
git add linux-commands.md
git commit -m "Add Linux commands"
git switch main
git merge --no-ff feature/commands -m "Merge commands"
```

В отдельную ветку добавляется список команд. Затем изменения объединяются с main. Параметр `--no-ff` оставляет в истории отдельный коммит слияния.

== Подключение GitHub

Для подключения репозитория `devops-lab5` на GitHub используются команды:

```sh
git remote add origin \
  https://github.com/ВАШ_ЛОГИН/devops-lab5.git
git push -u origin main
```

`origin` — имя удалённого репозитория. Команда `push` отправляет в него коммиты.

== Файл gitignore

В `.gitignore` записываются файлы, которые не нужно добавлять в репозиторий:

```sh
echo '*.log' > .gitignore
echo '*.tmp' >> .gitignore
echo '.venv/' >> .gitignore
mkdir -p .venv
touch sample.log sample.tmp .venv/example
git check-ignore sample.log sample.tmp .venv/example
git add .gitignore
git commit -m "Ignore temporary files"
```

`git check-ignore` показывает, что три тестовых файла подходят под правила.

== Конфликт при слиянии

Для примера в двух ветках изменяется одна и та же строка файла:

```sh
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
```

При слиянии возникает конфликт: Git не может сам выбрать одну из двух строк. В файле появляются оба варианта с разделителями.

#align(center, block(breakable: false)[
  #image("screens/conflict.png", width: 80%)
  Рисунок 1 - Конфликт при слиянии веток
])

Для разрешения конфликта в файле оставляется итоговая строка, затем создаётся коммит:

```sh
echo "Description combines main and feature" > conflict.txt
git add conflict.txt
git commit -m "Resolve description conflict"
git log --oneline --graph --all
git status --short
```

В результате конфликт разрешён, а изменения сохранены в истории.

#align(center, block(breakable: false)[
  #image("screens/history.png", width: 80%)
  Рисунок 2 - История коммитов
])

= Вывод

Разобраны основные команды Linux, работа с файлами и запуск shell-скрипта. На локальном репозитории проверены создание коммитов, работа с ветками, слияние и разрешение конфликта.
