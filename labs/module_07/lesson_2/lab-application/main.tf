variable "config" {
  type = object({
    name           = string
    redis_endpoint = optional(string)
  })
}

resource "terraform_data" "application" {
  input = {
    name           = var.config.name
    redis_endpoint = var.config.redis_endpoint
  }
}

output "received_redis_endpoint" {
  value = terraform_data.application.output.redis_endpoint
}
