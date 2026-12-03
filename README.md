# Домашнее задание к занятию «Базы данных»

**Чернецов Артем**

## Задание 1. Проектирование базы данных

### Анализ исходного Excel

В [исходном файле](https://github.com/netology-code/sdb-homeworks/blob/main/resources/hw-12-1.xlsx) один лист, 29 заполненных строк и 8 столбцов. Пустых ячеек в этих строках и полностью совпадающих строк нет. Типы и число уникальных значений проверены с помощью `openpyxl`.

| Столбец | Тип значения в Excel | Уникальных значений из 29 |
| --- | --- | ---: |
| ФИО сотрудника | Строка | 29 |
| Оклад | Строка | 26 |
| Должность | Строка | 15 |
| Тип подразделения | Строка | 3 |
| Структурное подразделение | Строка | 16 |
| Дата найма | Целое число | 28 |
| Адрес филиала | Строка | 3 |
| Проект на который назначен | Строка | 28 |

Типы подразделений — «Группа», «Департамент» и «Отдел». У двух названий подразделений есть по два филиала, поэтому всего получается 18 сочетаний подразделения и филиала. Один проект указан у двух сотрудников. В семи должностях оклад различается между сотрудниками.

Все даты записаны числами в формате `ДДММГГ`. У семи значений потерян начальный ноль, их нужно дополнить слева до шести цифр. Все 29 значений после этого разбираются как календарные даты 2012–2020 годов и хранятся как `date`. Оклады записаны строками с точкой и двумя десятичными знаками. При импорте их можно преобразовать через `Decimal` и хранить в `numeric(12,2)`.

### Таблицы

В схеме семь таблиц. Идентификаторы справочников и сотрудников имеют тип `integer` и формируются через `GENERATED ALWAYS AS IDENTITY`.

| Таблица | Назначение | Столбцы и ограничения |
| --- | --- | --- |
| `positions` | Справочник должностей | `position_id integer` — PK<br>`name text` — название, NOT NULL, UNIQUE |
| `department_types` | Справочник типов подразделений | `department_type_id integer` — PK<br>`name text` — название, NOT NULL, UNIQUE |
| `branches` | Филиалы | `branch_id integer` — PK<br>`address text` — адрес, NOT NULL, UNIQUE |
| `departments` | Подразделения по филиалам | `department_id integer` — PK<br>`name text` — название, NOT NULL<br>`department_type_id integer` — FK на `department_types`, NOT NULL<br>`branch_id integer` — FK на `branches`, NOT NULL<br>`UNIQUE (branch_id, name)` |
| `employees` | Сотрудники и условия найма | `employee_id integer` — PK<br>`full_name text` — ФИО, NOT NULL<br>`salary numeric(12,2)` — оклад, NOT NULL, неотрицательный<br>`hire_date date` — дата найма, NOT NULL<br>`position_id integer` — FK на `positions`, NOT NULL<br>`department_id integer` — FK на `departments`, NOT NULL |
| `projects` | Справочник проектов | `project_id integer` — PK<br>`name text` — название, NOT NULL, UNIQUE |
| `employee_projects` | Назначения на проекты | `employee_id integer` — FK на `employees`<br>`project_id integer` — FK на `projects`<br>Оба поля составляют PK и обязательны |

Для текстовых полей `CHECK` запрещает пустые значения и строки из пробелов. ФИО не имеет ограничения UNIQUE, поскольку у разных сотрудников может быть одинаковое имя.

У одного филиала может быть несколько подразделений. Каждый тип может использоваться в нескольких подразделениях. У одной должности или подразделения может быть несколько сотрудников. Сотрудник связан с проектами через `employee_projects`. Это связь многие ко многим, где составной ключ запрещает повтор одного назначения.

![ER-диаграмма модели](img/er-diagram.png)

[Исходник ER-диаграммы Graphviz](diagram/er-diagram.dot)

## Задание 2*. Функциональные зависимости

- `employee_id → full_name, salary, hire_date, position_id, department_id`. Оклад и дата найма относятся к сотруднику. В исходнике 29 разных ФИО, но этого недостаточно, чтобы считать ФИО постоянным ключом.
- `department_id → name, department_type_id, branch_id`. Экземпляр подразделения подписан названием в рамках филиала, поэтому действует и `(branch_id, name) → department_type_id`. Одного названия для идентификации подразделения недостаточно.
- `position_id → name`, `department_type_id → name`, `branch_id → address`, `project_id → name`. Названия и адреса хранятся в соответствующих справочниках.
- В файле на сотрудника приходится один проект. Схема допускает несколько назначений, поэтому `employee_id → project_id` не является ограничением. Назначение идентифицируется парой `(employee_id, project_id)`.

По **рефлексивности** составной ключ назначения определяет каждый свой компонент. По **пополнению** из `department_id → branch_id` следует `(department_id, name) → (branch_id, name)`. По **транзитивности** из `employee_id → department_id`, `department_id → branch_id` и `branch_id → address` следует `employee_id → address`. Адрес поэтому достаточно хранить в `branches`. Декомпозиция неключевых атрибутов по таким зависимостям устраняет повторение, а внешние ключи позволяют восстановить отчёт соединением таблиц.

### Развёртывание PostgreSQL

На тренировочном Ubuntu Server 24.04 LTS запущен PostgreSQL **17.12** из образа `postgres:17`. Для него созданы отдельный проект Compose `netology-12-01`, контейнер `netology-12-01-postgres-1` и том `netology-12-01_pgdata`. Compose использует базу `netology_12_01`. Порт доступен только на локальном интерфейсе сервера. Для подключения DBeaver с Windows использовался SSH-туннель.

Файлы для воспроизведения

- [docker-compose.yml](docker-compose.yml) — конфигурация PostgreSQL, тома и проверки здоровья.
- [.env.example](.env.example) — шаблон для пароля. Скопируйте его в `.env` и заполните `POSTGRES_PASSWORD`.
- [schema.sql](schema.sql) — создание таблиц и ограничений.
- [verify.sql](verify.sql) — вывод структуры и проверка ограничений в транзакции.

На машине с Docker Compose первый запуск выглядит так.

```bash
docker compose up -d --wait
docker compose exec -T postgres psql -X -v ON_ERROR_STOP=1 -U netology -d netology_12_01 < schema.sql
docker compose exec -T postgres psql -X -v ON_ERROR_STOP=1 -U netology -d netology_12_01 < verify.sql
```

Команда со `schema.sql` рассчитана на новую пустую базу. `verify.sql` можно запустить повторно. Проверочные строки откатываются.

### Результаты проверки

- Каталог PostgreSQL показал **7 таблиц, 20 столбцов, 7 первичных и 6 внешних ключей**.
- Проверены назначения нескольких сотрудников на один проект и одного сотрудника на несколько проектов.
- База отклонила дубликат назначения, ссылку на отсутствующий проект и отрицательный оклад.
- После отката проверочной транзакции в таблицах сотрудников и назначений осталось по 0 строк. Записи из Excel не загружались.

[Фактический вывод psql](img/postgres-verification.txt)

![Структура из системного каталога PostgreSQL](img/postgres-diagram.png)

[Исходник диаграммы PostgreSQL](diagram/postgres-diagram.dot)

![Диаграмма реальной схемы public в DBeaver](img/dbeaver-diagram.png)

![Результат контрольного SQL-запроса в DBeaver](img/dbeaver-verification.png)
