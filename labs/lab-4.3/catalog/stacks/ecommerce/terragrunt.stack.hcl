unit "redis" {
  source = "${get_repo_root()}/catalog/units/service"
  path   = "redis"

  values = {
    name = "${values.environment}-redis"
  }
}

unit "application" {
  source = "${get_repo_root()}/catalog/units/service"
  path   = "application"

  values = {
    name = "${values.environment}-application"
  }
}
