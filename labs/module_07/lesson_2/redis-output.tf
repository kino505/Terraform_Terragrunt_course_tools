output "endpoint" {
  value = "${terraform_data.redis.output.name}.lab.internal"
}
