module "redis" {
 source = "../catalog/service"
 name = "redis"
}
module "storage" {
 source = "../catalog/service"
 name = "storage"
}
