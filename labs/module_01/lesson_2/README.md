# Упражнение: связь двух модулей

Продолжим лабораторную 1. Теперь один Terraform root будет запускать **два дочерних модуля**: `service` и `consumer`. Второй получит значение из output первого.

## Шаг 1. Создаём модуль consumer

В каталоге `lab1` добавьте файл `catalog/modules/consumer/main.tf`:

```hcl
variable "name" {
  type = string
}

resource "terraform_data" "consumer" {
  input = {
    name = var.name
  }
}

output "received_name" {
  value = terraform_data.consumer.output.name
}
```

В итоге структура проекта должна выглядеть так:

```text
lab1/
├── catalog/
│   └── modules/
│       ├── service/
│       │   └── main.tf
│       └── consumer/
│           └── main.tf
└── roots/
    ├── first/
    │   └── main.tf
    └── second/
        └── main.tf
```

## Шаг 2. Подключаем consumer к первому root

Содержимое `roots/first/main.tf` после дополнения:

```hcl
module "service" {
  source = "../../catalog/modules/service"
  name   = "alpha"
}

module "consumer" {
  source = "../../catalog/modules/consumer"
  name   = module.service.name
}
```

Обратите внимание на `module.service.name`. Это output из `catalog/modules/service/main.tf`, который мы объявили в предыдущем уроке. Мы не копируем строку `"alpha"` во второй модуль - Terraform сам передаст значение.

## Шаг 3. Инициализируем и проверяем

Перейдите в `lab1/roots/first`:

```bash
terraform init
terraform validate
terraform plan
terraform apply
terraform state list
```

Если в предыдущей лабораторной вы уже выполнили `destroy`, Terraform заново создаст оба учебных объекта `terraform_data`. В ином случае добавит только consumer.

Ожидаемые адреса в **одном state**:

```text
module.consumer.terraform_data.consumer
module.service.terraform_data.service
```

Проверим, что consumer получил значение:

```bash
terraform state show 'module.consumer.terraform_data.consumer'
```

В поле `input` должно быть `name = "alpha"`. Зависимость появилась из ссылки на output, без `depends_on`.

## Вопрос на понимание

Что изменится в границе ответственности, если consumer станет приложением, а service - общим Redis, которым пользуются ещё три проекта? Мы пока намеренно держим оба объекта в одном state, чтобы увидеть связь внутри root. Не делите state автоматически: сначала определите владельца и жизненный цикл.

После завершения упражнения в `roots/first` можно выполнить `terraform destroy`, если эти учебные ресурсы больше не нужны.
