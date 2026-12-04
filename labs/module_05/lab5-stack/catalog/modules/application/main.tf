variable "redis_endpoint" {
  type = string
}

resource "terraform_data" "application" {
  input = { redis_endpoint = var.redis_endpoint }
}

output "received_endpoint" {
  value = terraform_data.application.output.redis_endpoint
}
