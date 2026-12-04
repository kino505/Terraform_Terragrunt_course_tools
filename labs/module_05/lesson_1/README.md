# Практика: два независимых state

Создайте учебную Unit `platform`, Terraform-модуль которой выводит `output "cluster_name" { value = "lab-eks" }`.

Сделайте Unit `consumer` с блоком `dependency` из теории. Terraform-модуль потребителя должен объявлять `variable "cluster_name" { type = string }` и сохранять это значение в `terraform_data.consumer.input`.

Сначала примените Platform, затем выполните в Consumer:

```bash
terragrunt render --format json
terragrunt run -- plan
```

Здесь `terragrunt render --format json` выполняет очень полезную задачу - показывает вычисленную конфигурацию Terragrunt. Это не `plan` и не проверка фактического состояния ресурсов. Но при наличии `dependency` вычисление конфигурации может потребовать чтения outputs поставщика из backend. Поэтому `render` не всегда является полностью локальной командой, не требующей доступов. Это может показаться не очень то и нужным но не торопитесь с выводами. У нас же есть еще тесты:)  

Убедитесь, что в `inputs` пришёл `lab-eks`. А теперь подумайте, что изменится при переносе Platform state с local в S3. Владелец кластера не меняется.

Если конструкция пока не складывается, раскройте подсказку ниже. Она содержит **полный минимальный набор файлов** для самостоятельного воспроизведения. Сначала попробуйте написать их самостоятельно: самый полезный момент здесь - самим увидеть границу между двумя Terraform state.

<details>
<summary>Подсказка: структура проекта и содержимое всех файлов</summary>
<p>Создайте отдельный учебный каталог <code>lab5</code>. Это самостоятельное упражнение, не нужно менять рабочие каталоги лабораторной модуля 4.</p>
<pre><code>lab5/
├── modules/
│   ├── platform/main.tf
│   └── consumer/main.tf
└── live/
    ├── platform/terragrunt.hcl
    └── consumer/terragrunt.hcl
</code></pre>
<p><strong>1. <code>modules/platform/main.tf</code></strong></p>
<pre><code>output "cluster_name" {
  value = "lab-eks"
}
</code></pre>
<p>Платформенный Terraform Module публикует output. Реального EKS здесь нет и облачные ресурсы не создаются.</p>
<p><strong>2. <code>modules/consumer/main.tf</code></strong></p>
<pre><code>variable "cluster_name" {
  type = string
}

resource "terraform_data" "consumer" {
  input = {
    cluster_name = var.cluster_name
  }
}

output "received_cluster_name" {
  value = terraform_data.consumer.output.cluster_name
}
</code></pre>
<p><strong>3. <code>live/platform/terragrunt.hcl</code></strong></p>
<pre><code>terraform {
  source = "../../modules/platform"
}
</code></pre>
<p><strong>4. <code>live/consumer/terragrunt.hcl</code></strong></p>
<pre><code>terraform {
  source = "../../modules/consumer"
}

dependency "platform" {
  config_path = "../platform"
}

inputs = {
  cluster_name = dependency.platform.outputs.cluster_name
}
</code></pre>
<p><strong>5. Команды (из каталога <code>lab5</code>)</strong></p>
<pre><code>cd live/platform
terragrunt run -- init
terragrunt run -- apply

cd ../consumer
terragrunt render --format json
terragrunt run -- init
terragrunt run -- plan
terragrunt run -- apply
terragrunt run -- output
terragrunt run -- state list

cd ../platform
terragrunt run -- state list
</code></pre>
<p>Ожидаем: у Platform появляется output <code>cluster_name = "lab-eks"</code>, а Consumer получает его через <code>dependency.platform.outputs.cluster_name</code> и создаёт <code>terraform_data.consumer</code>. В state Platform нет ресурса Consumer, и наоборот. У Platform в этом упрощённом примере может не оказаться ресурсов в выводе <code>state list</code>: её Terraform state хранит output, а не управляемый ресурс. Это нормально.</p>
<p>Если хотите убрать учебный ресурс после проверки, выполните <code>terragrunt run -- destroy</code> сначала в <code>live/consumer</code>, затем в <code>live/platform</code>.</p>
</details>
