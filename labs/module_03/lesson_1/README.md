# Лабораторная: две Units, один каталог module

Создайте отдельный каталог лабораторной `lab3` и перенесите в `catalog/modules/service/main.tf` пример с `terraform_data` и переменной `name` из практики 1.1. Все приведённые далее пути относятся к корню `lab3`. Затем создайте два каталога:

```text
live/dev/service/terragrunt.hcl
live/test/service/terragrunt.hcl
```

В `live/dev/service/terragrunt.hcl`:

```hcl
terraform {
  source = "../../../catalog/modules/service"
}

inputs = {
  name = "dev"
}
```

В `live/test/service/terragrunt.hcl`:

```hcl
terraform {
  source = "../../../catalog/modules/service"
}

inputs = {
  name = "test"
}
```

Обе Units запускают одну реализацию непосредственно как root module. Различаются только входные параметры.

Из каждого каталога выполните:

```bash
terragrunt run -- plan
terragrunt run -- apply
terragrunt run -- state list
```

В каждой Unit ожидаем адрес `terraform_data.service`, без префикса `module.service`: в отличие от лабораторной 1.1, здесь нет вызывающего Terraform root с блоком `module`. Проверьте значение `input.name` командой `terragrunt run -- state show terraform_data.service` в каждой Unit: ожидаются `dev` и `test` соответственно.

Пока используйте локальные states и не перемещайте их. Обратите внимание, что Terragrunt создаёт рабочий каталог `.terragrunt-cache`.

Не добавляйте cache в Git. В конце выполните `terragrunt run -- destroy` в обеих Units.
