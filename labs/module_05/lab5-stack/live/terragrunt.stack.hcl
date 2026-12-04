unit "redis" {
  source = "../catalog/units/redis"
  path   = "redis"
}

unit "application" {
  source = "../catalog/units/application"
  path   = "application"

  autoinclude {
    dependency "redis" {
      config_path = unit.redis.path

      mock_outputs_allowed_terraform_commands = ["plan", "validate"]
      mock_outputs = {
        endpoint = "mock.invalid"
      }
    }

    inputs = {
      redis_endpoint = dependency.redis.outputs.endpoint
    }
  }
}
