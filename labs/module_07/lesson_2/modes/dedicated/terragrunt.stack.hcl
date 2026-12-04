unit "redis" {
  source = "${get_repo_root()}/catalog/units/generic"
  path   = "redis"
  values = {
    module_path = "lab-redis"
    config = {
      name = "ecommerce-dedicated-redis"
      port = 6379
    }
  }
}

unit "application" {
  source = "${get_repo_root()}/catalog/units/generic"
  path   = "application"
  values = {
    module_path = "lab-application"
    config = {
      name = "ecommerce-dedicated-app"
    }
  }

  autoinclude {
    dependency "redis" {
      config_path = unit.redis.path
    }
    inputs = {
      config = merge(values.config, {
        redis_endpoint = dependency.redis.outputs.endpoint
      })
    }
  }
}
