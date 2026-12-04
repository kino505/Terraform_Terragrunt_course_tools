unit "redis" {
  source = "${get_repo_root()}/catalog/units/generic"
  path   = "redis"

  values = {
    module_path = "lab-redis"
    config = {
      name = "ecommerce-dev-redis"
      port = 6379
    }
  }
}

unit "rds" {
  source = "${get_repo_root()}/catalog/units/generic"
  path   = "rds"

  values = {
    module_path = "lab-rds"
    config = {
      name    = "ecommerce-dev-db"
      engine  = "mysql"
      storage = 20
    }
  }
}
