variable "cluster_name" {
  type = string
}

resource "terraform_data" "consumer" {
  input = {
    cluster_name = var.cluster_name
  }
}

output "received_cluster_name" {
  value = terraform_data.consumer.output.cluster_name
}
