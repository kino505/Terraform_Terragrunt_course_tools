module "service" {
  source = "../../catalog/modules/service"
  name   = "alpha"
}

module "consumer" {
  source = "../../catalog/modules/consumer"
  name   = module.service.name
}
