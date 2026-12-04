terraform {
  source = "${get_repo_root()}/catalog/modules/service"
}

inputs = {
  name = values.name
}

locals {
 backend_defaults = read_terragrunt_config("${get_repo_root()}/live/backend.hcl").locals.config
}
remote_state {
 backend = "s3"
 generate = {
 path = "backend.tf"
 if_exists = "overwrite_terragrunt"
 }
 config = merge(local.backend_defaults, { key = "${values.state_id}/terraform.tfstate" })
}
