stack "dev" {
  source = "../../catalog/stacks/ecommerce"
  path   = "dev"
  values = { environment = "dev" }
}

stack "test" {
  source = "../../catalog/stacks/ecommerce"
  path   = "test"
  values = { environment = "test" }
}
