# Лабораторная: граф зависимостей в один вызов

У этой лабораторной две части. Сначала покажем красивый граф **даже без установленного Terragrunt**, используя готовый учебный DOT. Затем построим граф из реального учебного проекта `lab5`.

## 1. Что нужно установить

- **Python 3** (рекомендуем 3.10 или новее). Дополнительные Python-пакеты не нужны: только стандартная библиотека.
- **Terragrunt** в `PATH` для работы с реальными Units. Для учебного файла `.dot` Terragrunt не требуется.
- **Веб-браузер**. HTML использует Mermaid 11 из CDN, поэтому для отображения диаграммы при открытии страницы нужен интернет.

Не требуются Graphviz, Node.js, `npm` или `pip install`.

## 2. Установка tg-graph

Файлы программы хранятся в отдельном репозитории инструментов курса:

- [tg-graph - запускатель](https://github.com/kino505/Terraform_Terragrunt_course_tools/blob/main/tg-graph/tg-graph)
- [tg_graph.py - преобразователь DOT -> Mermaid](https://github.com/kino505/Terraform_Terragrunt_course_tools/blob/main/tg-graph/tg_graph.py)

Клонируйте [репозиторий инструмента](https://github.com/kino505/Terraform_Terragrunt_course_tools) отдельно от исходников курса. В его каталоге `tg-graph/` находятся оба Python-файла и примеры `.dot`.

В Linux выполните **из корня клонированного репозитория инструмента**:

```bash
mkdir -p "$HOME/.local/share/tg-graph" "$HOME/.local/bin"
cp tg-graph/tg-graph tg-graph/tg_graph.py "$HOME/.local/share/tg-graph/"
chmod +x "$HOME/.local/share/tg-graph/tg-graph"
ln -sf "$HOME/.local/share/tg-graph/tg-graph" "$HOME/.local/bin/tg-graph"
export PATH="$HOME/.local/bin:$PATH"
command -v tg-graph
```

Если вы используете другую систему, можно обойтись без установки в `PATH` и запускать `python3 путь/к/tg-graph`.

## 3. Первый граф из готового DOT

В отдельном репозитории инструмента лежат `tg-graph/examples/platform-consumer.dot` и `tg-graph/examples/ecommerce.dot`.

Из корня репозитория:

```bash
tg-graph --dot tg-graph/examples/platform-consumer.dot --direction LR --execution-order
```

Скрипт создаст **в текущем рабочем каталоге**:

```text
.tg-graph/
├── graph.mmd
└── graph.html
```

Если браузер не открылся автоматически, откройте `.tg-graph/graph.html` сами. Должен получиться простой граф из первой картинки.

Следующая команда строит **другой граф** с вложенным Stack:

```bash
tg-graph --dot tg-graph/examples/ecommerce.dot
```

Обратите внимание: файлы `graph.mmd` и `graph.html` **перезаписываются** при каждом запуске в том же каталоге. Если нужна история картинок, копируйте результаты под разными именами.

## 4. Граф из настоящей лабораторной

Перейдите в каталог `lab5/live` из первой лабораторной модуля 5 (там должны быть `platform` и `consumer` с рабочими `terragrunt.hcl`). Сначала посмотрите исходный DOT:

```bash
terragrunt dag graph
```

Теперь нарисуйте диаграмму:

```bash
tg-graph --direction LR --execution-order
```

**Проверка:** если Consumer действительно содержит `dependency "platform"`, на схеме должна появиться связь между ними. Если связи нет, не дорисовывайте стрелку вручную, а проверьте сам `dependency` и каталог запуска.

`tg-graph` не выполняет `plan`, `apply` и `destroy`. Он только читает граф и сохраняет диаграмму.

## 5. Разбираемся с направлением стрелок

Попробуйте:

```bash
tg-graph --no-open
tg-graph --execution-order --direction LR --no-open
cat .tg-graph/graph.mmd
```

Первый вызов показывает зависимый элемент -> зависимость. Второй - зависимость -> зависимый элемент. **Сама зависимость не меняется**, изменяется только способ её изображения.

## 6. Что лежит внутри программы

Инструмент состоит из двух Python-файлов: `tg_graph.py` разбирает ограниченный формат DOT от Terragrunt и создаёт Mermaid, а `tg-graph` запускает Terragrunt, записывает HTML и открывает браузер. Это не универсальный парсер формата Graphviz DOT.

Чтобы не поддерживать **две расходящиеся копии исходников**, полный код больше не дублируется в тексте курса. Актуальные файлы находятся в [отдельном репозитории tg-graph](https://github.com/kino505/Terraform_Terragrunt_course_tools/tree/main/tg-graph).

Для самостоятельного изучения найдите в `tg_graph.py` функции `parse_dot()`, `path_parts()` и `render()`. Ответьте себе: как программа различает Units и вложенные Stacks? Почему результат `tg-graph` нельзя использовать вместо `terraform plan`?

## 7. Небольшое самостоятельное задание

Добавьте в `platform-consumer.dot` третью Unit `monitoring`, которая зависит от `consumer`. Постройте граф снова в режиме `--execution-order --direction LR`. Убедитесь, что порядок соответствует вашей новой зависимости.

**Важная граница:** это упражнение меняет только учебный DOT, а не реальные Terragrunt Units и не инфраструктуру. Если захотите получить такую же картинку из `terragrunt dag graph`, зависимость должна существовать в самой конфигурации Terragrunt.

## Очистка

Для этой лабораторной нечего удалять из облака. Если графы больше не нужны, можно удалить только созданный каталог `.tg-graph` **в том рабочем каталоге, где вы запускали скрипт**.
