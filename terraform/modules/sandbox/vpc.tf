# VPC for the sandbox
resource "google_compute_network" "sandbox_vpc" {
  name                    = "${var.sandbox_config.name}-vpc"
  auto_create_subnetworks = false
  project                 = var.sandbox_config.project_id

  description = "Isolated VPC for sandbox ${var.sandbox_config.name}"
}

# Private subnet for the sandbox
resource "google_compute_subnetwork" "sandbox_subnet" {
  name          = "${var.sandbox_config.name}-subnet"
  ip_cidr_range = "10.${var.sandbox_config.sandbox_id}.0.0/24"
  region        = var.sandbox_config.region
  network       = google_compute_network.sandbox_vpc.id
  project       = var.sandbox_config.project_id

  private_ip_google_access = true

  description = "Private subnet for sandbox ${var.sandbox_config.name}"
}
