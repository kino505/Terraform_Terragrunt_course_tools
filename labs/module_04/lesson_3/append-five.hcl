stack "stage" {
  source = "../../catalog/stacks/ecommerce"
  path   = "stage"
  values = { environment = "stage" }
}

stack "qa-alex" {
  source = "../../catalog/stacks/ecommerce"
  path   = "qa-alex"
  values = { environment = "qa-alex" }
}

stack "qa-demo" {
  source = "../../catalog/stacks/ecommerce"
  path   = "qa-demo"
  values = { environment = "qa-demo" }
}
