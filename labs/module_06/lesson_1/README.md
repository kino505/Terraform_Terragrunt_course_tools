# Лабораторная: перенос пути Unit

Для этого упражнения нужен **заранее созданный учебный S3 bucket** с подходящими IAM-разрешениями и включённым версионированием. Практика использует реальное удалённое хранилище state, но Terraform-ресурсы будут только `terraform_data`: реальные Redis и другие облачные сервисы создавать не нужно. Укажите существующий bucket вместо условного `my-state-bucket` из теории.

Используйте шаблон Unit с `locals.backend_defaults` и `remote_state` из урока 6.1. В Stack передайте `values = { state_id = "lab/ecommerce/redis" }` учебной Redis Unit. Перед первым `apply` проверьте вычисленный `key` через `terragrunt render --format json` и убедитесь, что он относится только к вашему учебному окружению.

Создайте учебную Redis Unit со `state_id = "lab/ecommerce/redis"`. Примените и убедитесь, что state доступен через `terragrunt run -- state list`.

Теперь поменяйте в Stack только `path = "redis"` на `path = "cache/redis"`. Сохраните `state_id` прежним. Выполните:

```bash
terragrunt stack generate
cd .terragrunt-stack/cache/redis
terragrunt render --format json
terragrunt run -- state list
terragrunt run -- plan
```

Ожидаем прежний key, ресурсы с теми же ID и `No changes`. Не запускайте одновременно старую и новую Units, если старый сгенерированный каталог остался на диске.
