# Лабораторная: dedicated, shared и disabled для одного приложения

В уроке 7.1 мы сделали `constructor-lab` с Generic Unit и учебным модулем Redis. Теперь проверим важнейшую архитектурную идею: **один Terraform-модуль Application должен работать с разными источниками Redis endpoint**, не становясь владельцем общего сервиса.

Чтобы не смешивать учебные состояния при переключении режимов, мы создадим **три независимые композиции** в одном репозитории. Это безопаснее, чем менять уже применённую Unit и делать вид, будто её прежние ресурсы исчезнут сами собой.

## 1. Подготовка: что уже должно существовать?

Эта лабораторная **продолжает урок 7.1**. У вас должны быть:

```text
constructor-lab/
├── catalog/
│   ├── modules/
│   │   ├── lab-redis/main.tf
│   │   └── lab-rds/main.tf
│   └── units/generic/terragrunt.hcl
└── live/
    ├── modules.hcl
    └── terragrunt.stack.hcl
```

Выполняйте команды из корня `constructor-lab`, если не указано другое.

Добавьте каталоги:

```bash
mkdir -p catalog/modules/lab-application
mkdir -p live/modes/{dedicated,shared,disabled}
```

Если оболочка не поддерживает фигурные скобки, создайте три каталога по отдельности.

## 2. Дополняем Redis учебным output

В файле `catalog/modules/lab-redis/main.tf` **после существующего output `component_name`** допишите:

```hcl
output "endpoint" {
  value = "${terraform_data.redis.output.name}.lab.internal"
}
```

Получится условный адрес вида `ecommerce-dev-redis.lab.internal`. Это **строка для эксперимента**, а не настоящий Redis-сервер.

Не создавайте второй файл с повторным ресурсом `terraform_data.redis` — мы расширяем существующий модуль из урока 7.1.

## 3. Создаём Terraform-модуль Application

Файл `catalog/modules/lab-application/main.tf`:

```hcl
variable "config" {
  type = object({
    name           = string
    redis_endpoint = optional(string)
  })
}

resource "terraform_data" "application" {
  input = {
    name           = var.config.name
    redis_endpoint = var.config.redis_endpoint
  }
}

output "received_redis_endpoint" {
  value = terraform_data.application.output.redis_endpoint
}
```

Обратите внимание на `optional(string)`. Это **новая конструкция Terraform**: поле может отсутствовать или иметь значение `null`. Таким образом один Terraform-модуль принимает endpoint и в случае dedicated, и в случае shared, и в случае disabled.

Generic Unit из предыдущего урока менять **не нужно**: она по-прежнему передаёт `values.config` целиком.

## 4. Dedicated: приложение читает output своего Redis

Файл `live/modes/dedicated/terragrunt.stack.hcl`:

```hcl
unit "redis" {
  source = "${get_repo_root()}/catalog/units/generic"
  path   = "redis"
  values = {
    module_path = "lab-redis"
    config = {
      name = "ecommerce-dedicated-redis"
      port = 6379
    }
  }
}

unit "application" {
  source = "${get_repo_root()}/catalog/units/generic"
  path   = "application"
  values = {
    module_path = "lab-application"
    config = {
      name = "ecommerce-dedicated-app"
    }
  }

  autoinclude {
    dependency "redis" {
      config_path = unit.redis.path
    }
    inputs = {
      config = merge(values.config, {
        redis_endpoint = dependency.redis.outputs.endpoint
      })
    }
  }
}
```

Внимательно посмотрите: **Application не создаёт Redis**. Она лишь читает output другого Terraform root и получает его как входной параметр.

Из корня `constructor-lab`:

```bash
cd live/modes/dedicated
terragrunt stack generate
terragrunt dag graph
```

В графе должна появиться зависимость Application → Redis.

Теперь применим **только** учебный Redis:

```bash
cd .terragrunt-stack/redis
terragrunt run -- apply
terragrunt run -- output
```

Проверьте `endpoint`. Затем применим учебное приложение:

```bash
cd ../application
terragrunt render --format json
terragrunt run -- plan
terragrunt run -- apply
terragrunt run -- output
```

Ожидаемый `received_redis_endpoint` — `"ecommerce-dedicated-redis.lab.internal"`. Так мы проверили **реальную передачу Terraform output между двумя независимыми states** (но реальные облачные ресурсы не создавали).

## 5. Shared: приложение знает только внешний адрес

Вернитесь в корень `constructor-lab` (например, через `git rev-parse --show-toplevel`) и создайте файл `live/modes/shared/terragrunt.stack.hcl`:

```hcl
unit "application" {
  source = "${get_repo_root()}/catalog/units/generic"
  path   = "application"

  values = {
    module_path = "lab-application"
    config = {
      name           = "ecommerce-shared-app"
      redis_endpoint = "shared-redis.lab.internal"
    }
  }
}
```

Здесь **вообще нет Redis Unit**. Приложение получает адрес уже существующего сервиса из настроек. В нашем учебном случае сам сервис условный.

```bash
cd live/modes/shared
terragrunt stack generate
terragrunt dag graph
cd .terragrunt-stack/application
terragrunt render --format json
terragrunt run -- plan
```

Проверьте, что в `inputs.config.redis_endpoint` находится `shared-redis.lab.internal`, а зависимость от Redis в графе отсутствует.

Состояние Redis из предыдущего упражнения **не используется и не изменяется**. Пример shared не создаёт и не удаляет его.

## 6. Disabled: Redis не нужен

Вернитесь в корень `constructor-lab` (`cd "$(git rev-parse --show-toplevel)"`). Создайте `live/modes/disabled/terragrunt.stack.hcl`:

```hcl
unit "application" {
  source = "${get_repo_root()}/catalog/units/generic"
  path   = "application"

  values = {
    module_path = "lab-application"
    config = {
      name           = "ecommerce-disabled-app"
      redis_endpoint = null
    }
  }
}
```

Перейдите в `live/modes/disabled` и выполните:

```bash
cd "$(git rev-parse --show-toplevel)/live/modes/disabled"
terragrunt stack generate
terragrunt dag graph
cd .terragrunt-stack/application
terragrunt render --format json
terragrunt run -- plan
```

Теперь `redis_endpoint` должен быть **`null`**, а не строкой `"null"`. Убедитесь, что Application не имеет зависимости от отсутствующего Redis.

## 7. Где же enabled? Проверим и эту конструкцию

Создадим отдельный **четвёртый** учебный вариант, чтобы не затронуть уже применённый dedicated и не менять shared/disabled. Вернитесь в корень `constructor-lab`, затем создайте `live/modes/conditional/terragrunt.stack.hcl`:

```bash
cd "$(git rev-parse --show-toplevel)"
mkdir -p live/modes/conditional
```

Содержимое файла:

```hcl
locals {
  redis_mode = "shared"
}

unit "redis" {
  source  = "${get_repo_root()}/catalog/units/generic"
  path    = "redis"
  enabled = local.redis_mode == "dedicated"

  values = {
    module_path = "lab-redis"
    config = {
      name = "conditional-redis"
      port = 6379
    }
  }
}

unit "application" {
  source = "${get_repo_root()}/catalog/units/generic"
  path   = "application"
  values = {
    module_path = "lab-application"
    config = {
      name           = "conditional-app"
      redis_endpoint = "shared-redis.lab.internal"
    }
  }
}
```

Сначала попробуйте:

```bash
cd live/modes/conditional
terragrunt stack generate
find .terragrunt-stack -name terragrunt.hcl -print
```

При `redis_mode = "shared"` в **новой композиции** должна появиться только Application. Смените значение на `"dedicated"`, снова выполните генерацию и найдите Redis Unit. Обратите внимание: мы **не** добавляли `dependency` в Application, поэтому одно лишь появление Redis Unit ещё не означает, что Application начала читать её endpoint. Эту связь требуется описать отдельно, как в разделе dedicated.

Никаких `apply` в четвёртом варианте не делаем. А при повторной генерации проверяем фактический состав, не делая выводов только по наличию старых каталогов.

## 8. Убираем только учебные объекты

В этой лабораторной мы делали `apply` **только в dedicated**. Прежде чем удалять что-либо, убедитесь, что находитесь в каталоге именно этой лабораторной:

```bash
cd "$(git rev-parse --show-toplevel)/live/modes/dedicated"
terragrunt stack run -- destroy
```

Команда должна удалить учебную Application раньше Redis согласно графу зависимостей. Не удаляйте каталоги с state вручную, пока не выполнен `destroy`. Для shared и disabled, где мы делали только `plan`, удалять нечего.

## Контрольные вопросы

Почему `disabled` — не то же самое, что `destroy`? Почему shared Redis остаётся платформенным ресурсом, хотя приложение использует его endpoint? И почему **одна Generic Unit не означает один общий Terraform state**?

**Итог:** мы построили три варианта *одной* Application, сохранив общий интерфейс Terraform и независимость компонентов. Следующий шаг в реальном проекте — научиться описывать переходы между режимами так, чтобы не потерять данные и не оставить инфраструктуру без владельца.
