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
