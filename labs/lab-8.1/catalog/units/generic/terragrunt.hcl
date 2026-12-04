locals {
  catalog = read_terragrunt_config(
    "${get_repo_root()}/live/modules.hcl"
  ).locals

  module_root   = try(values.module_root, local.catalog.module_root)
  module_source = "${local.module_root}/${values.module_path}"
}

terraform {
  source = local.module_source
}

inputs = {
  config = values.config
}
