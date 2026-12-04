stack "qa-new" {
  source = "../../catalog/stacks/ecommerce"
  path   = "qa-new"
  values = { environment = "qa-new" }
}
