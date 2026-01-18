# Compute Engine VM for the sandbox
resource "google_compute_instance" "sandbox_vm" {
  name         = "${var.sandbox_config.name}-vm"
  machine_type = var.sandbox_config.machine_type
  zone         = var.sandbox_config.zone
  project      = var.sandbox_config.project_id

  tags = [
    "${var.sandbox_config.name}-internal",
    "${var.sandbox_config.name}-ssh"
  ]

  boot_disk {
    initialize_params {
      image = var.sandbox_config.vm_image
      size  = 20
      type  = "pd-standard"
    }
  }

  network_interface {
    network    = google_compute_network.sandbox_vpc.name
    subnetwork = google_compute_subnetwork.sandbox_subnet.name

    # Only assign external IP if explicitly enabled
    dynamic "access_config" {
      for_each = var.sandbox_config.enable_external_ip ? [1] : []
      content {
        # Ephemeral external IP
      }
    }
  }

  service_account {
    email = google_service_account.sandbox_sa.email
    scopes = [
      "https://www.googleapis.com/auth/cloud-platform",
      "https://www.googleapis.com/auth/bigquery",
      "https://www.googleapis.com/auth/logging.write",
      "https://www.googleapis.com/auth/monitoring.write"
    ]
  }

  metadata = {
    enable-oslogin = "TRUE"
  }

  metadata_startup_script = <<-EOF
    #!/bin/bash
    # Basic startup script
    apt-get update
    apt-get install -y curl wget
    echo "Sandbox ${var.sandbox_config.name} VM is ready"
  EOF

  description = "Compute instance for sandbox ${var.sandbox_config.name}"

  depends_on = [
    google_compute_subnetwork.sandbox_subnet,
    google_service_account.sandbox_sa
  ]
}
