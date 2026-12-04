# Лабораторная: одна реализация, два запуска

Создадим безопасный пример - `terraform_data` создаёт запись управляемого объекта в Terraform state, но не выделяет облачные ресурсы.

```text
lab1/
├── catalog/modules/service/main.tf
├── roots/first/main.tf
└── roots/second/main.tf
```

В `catalog/modules/service/main.tf`:

```hcl
variable "name" { type = string }

resource "terraform_data" "service" {
  input = { name = var.name }
}

output "name" {
  value = terraform_data.service.output.name
}
```

Здесь `terraform_data` — встроенный ресурс Terraform (доступен начиная с Terraform 1.4), не требующий отдельного облачного провайдера. Через `input` мы передаём объект с полем `name`, а атрибут `output` возвращает сохранённое значение. Блок `output "name"` делает это значение доступным вызывающему модулю. Так мы можем изучать границы state без облачных ресурсов.

В `roots/first/main.tf`:

```hcl
module "service" {
  source = "../../catalog/modules/service"
  name   = "alpha"
}
```

Путь `source` вычисляется относительно каталога вызывающего модуля. Здесь оба root используют одну реализацию, но передают ей разные значения.

Сделайте второй root с `name = "beta"`. Выполните в каждом каталоге:

```bash
terraform init
terraform apply
terraform state list
```

При стандартном локальном backend каждый root хранит собственный `terraform.tfstate`. В адресе `module.service.terraform_data.service` первая пара обозначает вызов дочернего модуля, вторая — тип и имя ресурса внутри него.

Оба покажут адрес `module.service.terraform_data.service`, но это **разные состояния и разные объекты**. Один адрес ресурса не делает их одним экземпляром. **Сохраните результат `roots/first` для следующего урока:** там мы добавим второй дочерний модуль и посмотрим на зависимость между ними. Второй root (`roots/second`) можно удалить командой `terraform destroy` из его каталога. Если вы уже удалили оба, ничего страшного - в следующей лабораторной просто снова выполните `terraform apply` в `roots/first`.
