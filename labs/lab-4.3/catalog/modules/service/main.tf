variable "name" {
  type = string
}

resource "terraform_data" "service" {
  input = {
    name = var.name
  }
}

output "name" {
  value = terraform_data.service.output.name
}
