terraform {
  source = "../../modules/consumer"
}

dependency "platform" {
  config_path = "../platform"
}

inputs = {
  cluster_name = dependency.platform.outputs.cluster_name
}
