terraform {
  source = "${get_repo_root()}/catalog/modules/service"
}

inputs = {
  name = values.name
}
