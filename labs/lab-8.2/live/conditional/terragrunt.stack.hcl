locals {
  redis_mode = "shared"
}

unit "redis" {
  source  = "${get_repo_root()}/catalog/units/generic"
  path    = "redis"
  enabled = local.redis_mode == "dedicated"

  values = {
    module_path = "lab-redis"
    config = {
      name = "conditional-redis"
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
      name           = "conditional-app"
      redis_endpoint = "shared-redis.lab.internal"
    }
  }
}
