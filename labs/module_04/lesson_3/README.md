# Лабораторная: пять окружений без копирования Units

Это продолжение лабораторной 4.2. У нас уже есть локальный репозиторий `stack-lab` с Terraform-модулем `catalog/modules/service` и шаблоном Unit `catalog/units/service`.

**Никаких AWS-ресурсов здесь нет.** Каждый компонент будет всего лишь `terraform_data`. Но структуру сделаем такую же, как в настоящем инфраструктурном проекте.

## Шаг 0. Проверяем исходные файлы

Из каталога `stack-lab`:

```bash
git rev-parse --show-toplevel
ls catalog/modules/service/main.tf
ls catalog/units/service/terragrunt.hcl
```

Первая команда должна указывать на **этот** `stack-lab`. Если вы проходили лабораторную 4.2 в другом каталоге, перейдите именно в него.

В шаблоне `catalog/units/service/terragrunt.hcl` должно оставаться:

```hcl
terraform {
  source = "${get_repo_root()}/catalog/modules/service"
}

inputs = {
  name = values.name
}
```

А Terraform Module `catalog/modules/service/main.tf` принимает переменную `name`, создаёт `terraform_data.service` и выдаёт output `name` - всё как в предыдущем уроке. **Ничего из этих двух файлов переписывать не нужно.**

## Шаг 1. Шаблон целого Ecommerce Stack

Создайте новый каталог:

```bash
mkdir -p catalog/stacks/ecommerce
```

Содержимое `catalog/stacks/ecommerce/terragrunt.stack.hcl`:

```hcl
unit "redis" {
  source = "${get_repo_root()}/catalog/units/service"
  path   = "redis"

  values = {
    name = "${values.environment}-redis"
  }
}

unit "application" {
  source = "${get_repo_root()}/catalog/units/service"
  path   = "application"

  values = {
    name = "${values.environment}-application"
  }
}
```

**Важный переход от лабораторной 4.2.** В предыдущей работе мы указывали `name = "dev-redis"` и `name = "dev-application"` прямо в `live/terragrunt.stack.hcl`. Этот файл относился только к одному учебному Stack. Здесь мы создаём **новый шаблон** `catalog/stacks/ecommerce/terragrunt.stack.hcl`, который должен работать с любым окружением.

Не переносите прежние захардкоженные имена в этот новый файл. В нём обязательно используются выражения `"${values.environment}-redis"` и `"${values.environment}-application"`. Само значение `environment` поступит из родительского `stack "dev"`, `stack "test"` и последующих блоков.

Посмотрите внимательно: мы **не написали пять отдельных Redis**. Мы даже не написали ни одного имени окружения! Вместо конкретного `dev` используется `values.environment`.

Почему `unit.source` здесь указан через `get_repo_root()`? Потому что при генерации этот файл выполняется уже **внутри вложенного каталога** `.terragrunt-stack`. Относительный путь от исходного каталога шаблона мог бы указывать не туда. Мы используем один локальный Git-репозиторий, созданный в уроке 4.2.

## Шаг 2. Начнём с двух окружений: dev и test

Создайте отдельный каталог `live/environments`, чтобы **не смешивать** новые Stacks с результатами предыдущей лабораторной в `live/.terragrunt-stack`:

```bash
mkdir -p live/environments
```

Файл `live/environments/terragrunt.stack.hcl`:

```hcl
stack "dev" {
  source = "../../catalog/stacks/ecommerce"
  path   = "dev"
  values = { environment = "dev" }
}

stack "test" {
  source = "../../catalog/stacks/ecommerce"
  path   = "test"
  values = { environment = "test" }
}

```

Пока у нас **ровно два окружения**, `dev` и `test`. Каждое получит Redis и Application, но в родительском файле нет ни одного скопированного блока `unit "redis"`. До пяти окружений дойдём постепенно.

## Проверяем source перед генерацией

**Важная ловушка вложенных Stacks.** Файл `catalog/stacks/ecommerce/terragrunt.stack.hcl` копируется в сгенерированный каталог окружения. Поэтому строка `source = "../catalog/units/service"`, которая могла выглядеть разумно в исходном каталоге, **не сработает во вложенном Stack**. Terragrunt попытается искать Unit относительно `.terragrunt-stack/dev` или `.terragrunt-stack/test` и может выдать:

```text
failed to fetch unit redis
relative paths require a module with a pwd
```

Убедитесь, что в **обоих** блоках `unit` файла `catalog/stacks/ecommerce/terragrunt.stack.hcl` написано именно:

```hcl
source = "${get_repo_root()}/catalog/units/service"
```

Проверка из корня `stack-lab`:

```bash
git rev-parse --show-toplevel
grep -n 'source' catalog/stacks/ecommerce/terragrunt.stack.hcl
```

Оба `unit.source` должны указывать на шаблон Unit через `get_repo_root()`. Если в выводе видите `../catalog/units/service`, поправьте **исходный файл шаблона** и запустите генерацию снова. Не редактируйте автоматически созданные файлы внутри `.terragrunt-stack`: повторная генерация перезапишет их.

## Шаг 3. Генерируем и считаем Units

```bash
cd live/environments
terragrunt stack generate
find .terragrunt-stack -name terragrunt.hcl -print | sort
```

Сейчас ожидаем **четыре** файла `terragrunt.hcl`: по два для `dev` и `test`. Схематично:

```text
live/environments/
├── terragrunt.stack.hcl
└── .terragrunt-stack/
    ├── dev/
    │   ├── terragrunt.stack.hcl
    │   └── .terragrunt-stack/{redis,application}/terragrunt.hcl
    └── test/
        └── .terragrunt-stack/{redis,application}/terragrunt.hcl
```

Теперь найдите файлы значений. В частности, у вложенного Stack будет `terragrunt.values.hcl` с `environment`, а у каждой Unit - свой файл значений с `name`.

```bash
find .terragrunt-stack -name terragrunt.values.hcl -print | sort
```

Проследите цепочку передачи параметров **в обоих окружениях**, не ограничиваясь названиями каталогов:

```bash
cat .terragrunt-stack/dev/terragrunt.values.hcl
cat .terragrunt-stack/test/terragrunt.values.hcl

find .terragrunt-stack/dev -name terragrunt.values.hcl -print -exec cat {} \;
find .terragrunt-stack/test -name terragrunt.values.hcl -print -exec cat {} \;
```

В `dev` ожидаем `environment = "dev"`, а в Unit Redis - `name = "dev-redis"`. В `test` ожидаем `environment = "test"`, а в Unit Redis - `name = "test-redis"`. Для Application соответствующие значения - `dev-application` и `test-application`.

**Если у `test` получилось `dev-redis`**, значит в шаблоне Ecommerce остались жёстко заданные значения из лабораторной 4.2. Проверьте именно `catalog/stacks/ecommerce/terragrunt.stack.hcl`, а не сгенерированные файлы. После исправления шаблона запустите `terragrunt stack generate` повторно. К `plan` переходите только после того, как значения стали разными.

## Шаг 4. Смотрим планы для dev и test

```bash
terragrunt stack run -- plan
```

На этом этапе ожидаем **четыре плана**, по одному `terraform_data.service` для `dev-redis`, `dev-application`, `test-redis` и `test-application`.

Если планы корректны, в этом локальном учебном проекте примените их:

```bash
terragrunt stack run -- apply
```

Проверим знакомое окружение dev:

```bash
cd .terragrunt-stack/dev/.terragrunt-stack/redis
terragrunt run -- state list
terragrunt run -- output
cd ../../../..
```

Ожидаем `terraform_data.service` и output `name` со значением `dev-redis`. У `test/redis` тот же адрес ресурса, но другой state.

## Шаг 5. Доращиваем до обещанных пяти окружений

А вот теперь, когда два окружения проверены, **добавим три новых**. Откройте `live/environments/terragrunt.stack.hcl` и после блоков `dev` и `test` допишите:

```hcl
stack "stage" {
  source = "../../catalog/stacks/ecommerce"
  path   = "stage"
  values = { environment = "stage" }
}

stack "qa-alex" {
  source = "../../catalog/stacks/ecommerce"
  path   = "qa-alex"
  values = { environment = "qa-alex" }
}

stack "qa-demo" {
  source = "../../catalog/stacks/ecommerce"
  path   = "qa-demo"
  values = { environment = "qa-demo" }
}
```

Теперь запускаем генерацию из `live/environments`:

```bash
terragrunt stack generate
find .terragrunt-stack -name terragrunt.hcl -print | sort
```

Только **теперь** у нас пять окружений и десять Units. В дополнение к старым `dev` и `test` должны появиться `stage`, `qa-alex` и `qa-demo`, каждое с Redis и Application.

Проверьте, что новое окружение действительно получило свои параметры:

```bash
find .terragrunt-stack/qa-alex -name terragrunt.values.hcl -print
terragrunt stack run -- plan
```

После проверки плана можно применить всю учебную композицию:

```bash
terragrunt stack run -- apply
```

И только сейчас проверим `qa-alex` из каталога `live/environments`:

```bash
cd .terragrunt-stack/qa-alex/.terragrunt-stack/redis
terragrunt run -- output
cd ../../../..
```

Ожидаем output `name = "qa-alex-redis"`. Этот пример не возник из воздуха: мы только что **явно добавили** `stack "qa-alex"`.

## Шаг 6. Самое вкусное: шестое окружение

Добавьте в `live/environments/terragrunt.stack.hcl` шестой блок:

```hcl
stack "qa-new" {
  source = "../../catalog/stacks/ecommerce"
  path   = "qa-new"
  values = { environment = "qa-new" }
}
```

Снова:

```bash
terragrunt stack generate
find .terragrunt-stack/qa-new -name terragrunt.hcl -print
```

**Ожидаем ровно две новые Units**, Redis и Application, и ни одной скопированной конфигурации этих Units.

И теперь главный вопрос: если мы добавим `unit "storage"` в **один** шаблон `catalog/stacks/ecommerce/terragrunt.stack.hcl`, сколько новых Units создаст `terragrunt stack generate` для шести окружений?

Верно: **шесть** - по одной Storage Unit на окружение. В этой лабораторной специально не добавляем её, чтобы не смешивать две идеи.

## Уборка учебных ресурсов

Если выполняли `apply`, из `live/environments` выполните:

```bash
terragrunt stack run -- destroy
```

Это относится **только к учебному `stack-lab`**. Перед удалением убедитесь, что терминал находится именно в нём. Не удаляйте вручную state или сгенерированные каталоги до завершения очистки.

## Что мы доказали

Мы не просто научились делать две Units. Мы научились **один раз описать состав инфраструктуры и создавать столько её экземпляров, сколько нужно**.

Вот за это и стоило терпеть определения Unit и Stack в начале модуля. : )  

Но есть еще один вопрос, который меня занимал когда я это впервые изучал. Причем, у этого вопроса не было практического применения и он был скорее вызван любопытством больше - может ли Unit получить values из родительского стека стеков? Да вот в нашей цепочке если смотреть, то может ли Unit Redis оперировать значеним environment из самого верхнего стека? Ответ если коротко - да, но это будет иметь последствия. Причем, получить значения не проблема как таковая и есть даже не один способ сделать это. Terragrunt предоставляет функции find_in_parent_folders() и read_terragrunt_config(). Через них Unit может читать конфигурационные файлы из родительских каталогов. Но это будет означать, что мы привязались к структуре каталогов и это не всегда хорошо. Мы с этим столкнемся позже еще и не раз, особенно когда будет работать с файлами состояний (states). Есть разные пути и у них разные последствия, можно выбрать тот, который ближе вам и лучше отработает в вашей ситуации. Впереди еще столько интересного!
