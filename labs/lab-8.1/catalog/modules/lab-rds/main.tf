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
