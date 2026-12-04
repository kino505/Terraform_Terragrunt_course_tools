resource "terraform_data" "redis" {
  input = { endpoint = "redis.lab.internal" }
}

output "endpoint" {
  value = terraform_data.redis.output.endpoint
}
