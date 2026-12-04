variable "config" {
  type = object({
    name = string
    port = number
  })
}

resource "terraform_data" "security_group" {
  input = { name = "${var.config.name}-sg" }
}

resource "terraform_data" "parameter_group" {
  input = { name = "${var.config.name}-params" }
}

resource "terraform_data" "redis" {
  input = {
    name = var.config.name
    port = var.config.port
  }
}

output "component_name" {
  value = terraform_data.redis.output.name
}
