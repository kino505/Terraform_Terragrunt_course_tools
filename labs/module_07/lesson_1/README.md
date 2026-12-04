# Лабораторная: одна Generic Unit запускает Redis и RDS

В теории мы разобрали, **почему** нужна общая механика запуска. Теперь соберём её своими руками и убедимся, что одна и та же Generic Unit действительно может запускать **разные Terraform-модули**, передавая каждому его собственную конфигурацию.

Это **новая самостоятельная лабораторная**, не продолжение каталогов из модуля 6. Никаких AWS-ресурсов создавать не будем: Redis и RDS представлены учебными объектами `terraform_data`. Поэтому не нужны ни AWS-аккаунт, ни S3 bucket.

## Шаг 1. Создаём Git-репозиторий и каталоги

```bash
mkdir -p constructor-lab/catalog/modules/lab-redis
mkdir -p constructor-lab/catalog/modules/lab-rds
mkdir -p constructor-lab/catalog/units/generic
mkdir -p constructor-lab/live
cd constructor-lab
git init
git rev-parse --show-toplevel
```

Последняя команда должна показать корень **именно `constructor-lab`**. Это важно: в лабораторной мы используем `get_repo_root()`. Не размещайте `constructor-lab` внутри другого Git-репозитория, чтобы не путать пути.

## Шаг 2. Пишем два разных Terraform-модуля

Первый Terraform Module — `catalog/modules/lab-redis/main.tf`:

```hcl
variable "config" {
  type = object({
    name = string
    port = number
  })
}

resource "terraform_data" "security_group" {
  input = { name = "${var.config.name}-sg" }
}

resource "terraform_data" "parameter_group" {
  input = { name = "${var.config.name}-params" }
}

resource "terraform_data" "redis" {
  input = {
    name = var.config.name
    port = var.config.port
  }
}

output "component_name" {
  value = terraform_data.redis.output.name
}
```

Здесь **три** учебных объекта в одном Terraform root. Это не настоящие security group, parameter group и Redis. Они нужны лишь для демонстрации того, что модуль может реализовать сложный компонент как единое целое.

Второй Terraform Module — `catalog/modules/lab-rds/main.tf`:

```hcl
variable "config" {
  type = object({
    name    = string
    engine  = string
    storage = number
  })
}

resource "terraform_data" "security_group" {
  input = { name = "${var.config.name}-sg" }
}

resource "terraform_data" "subnet_group" {
  input = { name = "${var.config.name}-subnets" }
}

resource "terraform_data" "parameter_group" {
  input = { engine = var.config.engine }
}

resource "terraform_data" "database" {
  input = {
    name    = var.config.name
    engine  = var.config.engine
    storage = var.config.storage
  }
}

output "component_name" {
  value = terraform_data.database.output.name
}
```

Здесь **четыре** объекта. Оба модуля принимают `variable "config"`, но типы объектов **разные**. Обратите внимание: Redis ждёт `port`, а RDS ждёт `engine` и `storage`. Проверку этих полей выполняет Terraform.

## Шаг 3. Создаём modules.hcl

Файл `live/modules.hcl`:

```hcl
locals {
  module_root = "${get_repo_root()}/catalog/modules"
}
```

Это наш каталог общих настроек. Пока в нём один параметр — `module_root`. В больших репозиториях здесь может находиться карта источников, версий или другие соглашения, но не будем усложнять первый пример.

## Шаг 4. Пишем единственный шаблон Generic Unit

Файл `catalog/units/generic/terragrunt.hcl`:

```hcl
locals {
  catalog = read_terragrunt_config(
    "${get_repo_root()}/live/modules.hcl"
  ).locals

  module_root   = try(values.module_root, local.catalog.module_root)
  module_source = "${local.module_root}/${values.module_path}"
}

terraform {
  source = local.module_source
}

inputs = {
  config = values.config
}
```

Проверьте, можете ли вы рассказать, откуда получается каждое значение:

- `module_root` приходит из `modules.hcl` (или переопределяется `values.module_root`);
- `module_path` приходит из конкретного блока Stack;
- `module_source` собирает путь к Terraform-коду;
- `inputs.config` передаёт в Terraform весь объект `config`.

Мы пока **не** добавляем сюда `remote_state`. В этой лабораторной состояния локальные, как в ранних упражнениях курса.

## Шаг 5. Создаём Stack из двух Units

Файл `live/terragrunt.stack.hcl`:

```hcl
unit "redis" {
  source = "${get_repo_root()}/catalog/units/generic"
  path   = "redis"

  values = {
    module_path = "lab-redis"
    config = {
      name = "ecommerce-dev-redis"
      port = 6379
    }
  }
}

unit "rds" {
  source = "${get_repo_root()}/catalog/units/generic"
  path   = "rds"

  values = {
    module_path = "lab-rds"
    config = {
      name    = "ecommerce-dev-db"
      engine  = "mysql"
      storage = 20
    }
  }
}
```

В обоих случаях `unit.source` одинаков, но `values.module_path` различается. Это и есть идея лабораторной.

## Шаг 6. Генерируем и исследуем конфигурации

Из корня проекта:

```bash
cd live
terragrunt stack generate
find .terragrunt-stack -name terragrunt.hcl -print
```

Должны появиться два сгенерированных каталога: `redis` и `rds`.

Проверим результат вычисления исходного кода:

```bash
cd .terragrunt-stack/redis
terragrunt render --format json

cd ../rds
terragrunt render --format json
```

Найдите в результатах `terraform.source`. Для Redis он должен заканчиваться `/catalog/modules/lab-redis`, для RDS — `/catalog/modules/lab-rds`.

Если файл `modules.hcl` не найден, проверьте, что он находится именно по пути `live/modules.hcl` от корня Git-репозитория. Здесь мы намеренно не используем `find_in_parent_folders()`: другой одноимённый файл в промежуточном каталоге не должен переопределять общий каталог модулей. Если `get_repo_root()` указывает не туда, проверьте корень Git-репозитория.

## Шаг 7. Выполняем plans

```bash
cd ../..
terragrunt stack run -- plan
```

Ожидаем:

| Unit | Terraform-модуль | Новых учебных объектов |
|---|---|---|
| redis | lab-redis | 3 |
| rds | lab-rds | 4 |

У каждой Unit отдельный контекст запуска и **отдельный локальный state**, поскольку в примере нет общего remote backend. Один шаблон Generic Unit не означает один общий state.

При желании можно применить учебные объекты и проверить их:

```bash
terragrunt stack run -- apply

cd .terragrunt-stack/redis
terragrunt run -- state list

cd ../rds
terragrunt run -- state list
```

В первом списке ожидаем три адреса `terraform_data`, во втором — четыре.

## Шаг 8. Проверяем ценность Generic Unit

Допустим, нам нужен третий компонент `lab-queue`. Где придётся дописать новую реализацию? В `catalog/modules/lab-queue`. Где выбираем, включать ли компонент? В Stack. **Что менять в `catalog/units/generic/terragrunt.hcl`?** Ничего, если новый модуль принимает тот же вход `config`.

А если для всех компонентов потребуется единое оформление backend? Тогда добавляем соответствующую механику в **один** шаблон Generic Unit, используя материал шестого модуля и уникальные `state_id`.

## Очистка

Если делали `apply`, вернитесь в `constructor-lab/live` и выполните:

```bash
cd ../..
terragrunt stack run -- destroy
```

Команду выполняйте только в учебном проекте. Не удаляйте локальные states и `.terragrunt-stack` до `destroy`.

**Итог:** мы не уменьшили количество Terraform-модулей и не смешали границы состояния. Мы устранили копирование **механики запуска** — а это совсем другая задача.
