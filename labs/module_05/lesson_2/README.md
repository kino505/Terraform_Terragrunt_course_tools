# Лабораторная: от mock к настоящему output

Это самостоятельный пример, который **не требует AWS**. Имена Redis и Application обозначают учебные Units с `terraform_data`, а не реальные сервисы. Мы сделаем две Terraform-конфигурации и один Explicit Stack.

## Шаг 1. Создаём новый каталог

Работайте **вне** старого `stack-lab`, чтобы не менять выполненные примеры. Создайте новый Git-репозиторий `lab5-stack`:

```bash
mkdir -p lab5-stack/catalog/modules/{redis,application}
mkdir -p lab5-stack/catalog/units/{redis,application}
mkdir -p lab5-stack/live
cd lab5-stack
git init
```

Если ваша оболочка не поддерживает запись `{redis,application}`, создайте соответствующие два каталога отдельно.

Структура:

```text
lab5-stack/
├── catalog/
│   ├── modules/
│   │   ├── redis/main.tf
│   │   └── application/main.tf
│   └── units/
│       ├── redis/terragrunt.hcl
│       └── application/terragrunt.hcl
└── live/terragrunt.stack.hcl
```

## Шаг 2. Terraform-код Redis

Файл `catalog/modules/redis/main.tf`:

```hcl
resource "terraform_data" "redis" {
  input = { endpoint = "redis.lab.internal" }
}

output "endpoint" {
  value = terraform_data.redis.output.endpoint
}
```

Этот output появится в state после `apply`. Настоящего Redis здесь нет.

## Шаг 3. Terraform-код Application

Файл `catalog/modules/application/main.tf`:

```hcl
variable "redis_endpoint" {
  type = string
}

resource "terraform_data" "application" {
  input = { redis_endpoint = var.redis_endpoint }
}

output "received_endpoint" {
  value = terraform_data.application.output.redis_endpoint
}
```

## Шаг 4. Шаблоны Units

Файл `catalog/units/redis/terragrunt.hcl`:

```hcl
terraform {
  source = "${get_repo_root()}/catalog/modules/redis"
}
```

Файл `catalog/units/application/terragrunt.hcl`:

```hcl
terraform {
  source = "${get_repo_root()}/catalog/modules/application"
}
```

Здесь **нет dependency**. Шаблон Application переиспользуем: конкретную связь добавим на уровне Stack.

## Шаг 5. Stack и autoinclude

Файл `live/terragrunt.stack.hcl`:

```hcl
unit "redis" {
  source = "../catalog/units/redis"
  path   = "redis"
}

unit "application" {
  source = "../catalog/units/application"
  path   = "application"

  autoinclude {
    dependency "redis" {
      config_path = unit.redis.path

      mock_outputs_allowed_terraform_commands = ["plan", "validate"]
      mock_outputs = {
        endpoint = "mock.invalid"
      }
    }

    inputs = {
      redis_endpoint = dependency.redis.outputs.endpoint
    }
  }
}
```

`autoinclude` находится **внутри** `unit "application"`. Ссылка `unit.redis.path` вычисляется при генерации Stack, а `dependency.redis.outputs.endpoint` — при вычислении конфигурации потребителя.

## Шаг 6. Генерируем и проверяем mock

Из корня `lab5-stack`:

```bash
cd live
terragrunt stack generate
cat .terragrunt-stack/application/terragrunt.autoinclude.hcl
```

В автоматически созданном файле должны быть `dependency "redis"`, относительный `config_path` к Redis и входной параметр `redis_endpoint`.

Перейдите к Application:

```bash
cd .terragrunt-stack/application
terragrunt run -- plan
```

**Ожидаемое до apply Redis:** план использует `mock.invalid`. При `terragrunt render` до появления настоящего output могут действовать иные правила: `render` не входит в список разрешённых команд Terraform в `mock_outputs_allowed_terraform_commands`; поэтому для этой первой проверки используем именно `plan`. Не запускайте `apply` Application с mock: мы намеренно разрешили mock только для `plan` и `validate`. Если Terragrunt жалуется на инициализацию backend, выполните `terragrunt run -- init` и повторите `plan`.

## Шаг 7. Применяем только Redis

Из каталога Application:

```bash
cd ../redis
terragrunt run -- init
terragrunt run -- apply
terragrunt run -- output
```

Ожидаемый настоящий output:

```text
endpoint = "redis.lab.internal"
```

Теперь вернитесь к Application:

```bash
cd ../application
terragrunt render --format json
terragrunt run -- plan
terragrunt run -- apply
terragrunt run -- output
```

Теперь в `redis_endpoint` и `received_endpoint` ожидается `redis.lab.internal`, а не `mock.invalid`: доступный реальный output имеет приоритет.

## Шаг 8. Смотрим DAG и очищаем учебные объекты

Из `lab5-stack/live`:

```bash
cd ../..
terragrunt dag graph
terragrunt stack run -- destroy
```

Сначала проверяйте, что команда выполняется именно в **учебном** `lab5-stack/live`. Terragrunt должен учитывать зависимость Application от Redis и при удалении обратный порядок. Не удаляйте локальные states и каталог `.terragrunt-stack` до `destroy`.

## Что студент должен объяснить

Почему отсутствие output даёт mock только для `plan`? Почему после `apply` Redis значение стало настоящим? И почему у Application нет прав «владения» Redis, несмотря на dependency?
