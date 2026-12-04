unit "application" {
  source = "${get_repo_root()}/catalog/units/generic"
  path   = "application"

  values = {
    module_path = "lab-application"
    config = {
      name           = "ecommerce-disabled-app"
      redis_endpoint = null
    }
  }
}
