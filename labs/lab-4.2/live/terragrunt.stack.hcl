unit "redis" {
  source = "../catalog/units/service"
  path   = "redis"
  values = {
    name = "dev-redis"
  }
}

unit "application" {
  source = "../catalog/units/service"
  path   = "application"
  values = {
    name = "dev-application"
  }
}
