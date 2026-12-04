# Лабораторная: Stack, который создаёт две Units

В этой лабораторной мы ничего не создаём в облаке. Всё работает локально на `terraform_data`. Для работы нужны Terraform и Terragrunt.

## Шаг 1. Подготовка каталогов

Откройте терминал в родительском каталоге, где хотите создать новый проект `stack-lab`:

```bash
mkdir -p stack-lab/catalog/modules/service
mkdir -p stack-lab/catalog/units/service
mkdir -p stack-lab/live
cd stack-lab
git init
```

`git init` необходим в этом самостоятельном примере, потому что ниже используется функция `get_repo_root()`. Если вы поместили `stack-lab` внутрь другого Git-репозитория, учитывайте, что функция вернёт корень ближайшего репозитория. Для надёжности выполняйте упражнение в отдельном каталоге.

## Шаг 2. Реализация Terraform

Файл `catalog/modules/service/main.tf`:

```hcl
variable "name" {
  type = string
}

resource "terraform_data" "service" {
  input = {
    name = var.name
  }
}

output "name" {
  value = terraform_data.service.output.name
}
```

Это один Terraform Module. Он ещё ничего не знает ни о Stack, ни о Redis.

## Шаг 3. Создаём шаблон Unit

Файл `catalog/units/service/terragrunt.hcl`:

```hcl
terraform {
  source = "${get_repo_root()}/catalog/modules/service"
}

inputs = {
  name = values.name
}
```

Здесь `terraform.source` указывает **на Terraform Module**. Функция `get_repo_root()` делает путь независимым от глубины сгенерированного каталога.

Этот шаблон ждёт `values.name`. Пока никакого конкретного имени ему не передали.

## Шаг 4. Описываем состав Stack

Файл `live/terragrunt.stack.hcl`:

```hcl
unit "redis" {
  source = "../catalog/units/service"
  path   = "redis"
  values = {
    name = "dev-redis"
  }
}

unit "application" {
  source = "../catalog/units/service"
  path   = "application"
  values = {
    name = "dev-application"
  }
}
```

Здесь `unit.source` выбирает **шаблон Unit**, а не Terraform Module. Обратите внимание: оба блока используют один и тот же шаблон, но имеют разные `path` и `values.name`.

## Шаг 5. Генерируем Units

```bash
cd live
terragrunt stack generate
find .terragrunt-stack -type f | sort
```

Ожидаем два каталога внутри `.terragrunt-stack` - `redis` и `application`. В каждом появятся `terragrunt.hcl` и `terragrunt.values.hcl`.

Откройте оба файла. Найдите, где записаны имена `dev-redis` и `dev-application`, а где Terraform получает переменную `name`.

## Шаг 6. Проверяем Terraform plans

```bash
terragrunt stack run -- plan
```

Ожидаем два независимых запуска Terraform; каждый предложит создать свой `terraform_data.service` с соответствующим именем.

Теперь примените только учебную композицию:

```bash
terragrunt stack run -- apply
```

Проверим, что у каждой Unit собственный state:

```bash
cd .terragrunt-stack/redis
terragrunt run -- state list
terragrunt run -- output
cd ../application
terragrunt run -- state list
terragrunt run -- output
```

Адрес ресурса в обоих состояниях может быть одинаковым: `terraform_data.service`. Но значения outputs будут разными. Два одинаковых адреса в двух разных states - не один и тот же объект.

Когда закончите, вернитесь в `live` и удалите **только учебные ресурсы**:

```bash
cd ../..
terragrunt stack run -- destroy
```

Не удаляйте `.terragrunt-stack` вручную, пока не завершили работу со state: в этой лабораторной он локальный и может находиться в рабочем каталоге Terragrunt.

## Проверка понимания

Объясните без подсказки три строки:

- `unit.source` выбирает…
- `terraform.source` выбирает…
- `values.name` превращается в Terraform-переменную благодаря…

Если можете ответить, значит различие Stack и Unit стало не формальным определением, а понятным рабочим механизмом.
