# Configure the Google Cloud Provider
provider "google" {
  project = var.project_id
  region  = var.region
}

# Create sandbox environments
module "sandbox" {
  source = "./modules/sandbox"

  for_each = {
    for idx in range(var.sandbox_count) : "sandbox-${idx + 1}" => {
      sandbox_id         = idx + 1
      name               = "${var.sandbox_name_prefix}-${idx + 1}"
      project_id         = var.project_id
      region             = var.region
      zone               = var.zone
      machine_type       = var.vm_machine_type
      vm_image           = var.vm_image
      enable_external_ip = var.enable_external_ip
    }
  }

  sandbox_config = each.value
}
