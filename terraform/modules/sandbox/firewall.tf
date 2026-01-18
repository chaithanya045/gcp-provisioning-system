# Firewall rule: Allow internal communication within the sandbox VPC
resource "google_compute_firewall" "allow_internal" {
  name    = "${var.sandbox_config.name}-allow-internal"
  network = google_compute_network.sandbox_vpc.name
  project = var.sandbox_config.project_id

  allow {
    protocol = "icmp"
  }

  allow {
    protocol = "tcp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "udp"
    ports    = ["0-65535"]
  }

  source_ranges = [google_compute_subnetwork.sandbox_subnet.ip_cidr_range]
  target_tags   = ["${var.sandbox_config.name}-internal"]

  description = "Allow all internal traffic within sandbox ${var.sandbox_config.name}"
}

# Note: Cross-VPC traffic is blocked by default since:
# 1. Each sandbox has its own isolated VPC
# 2. No VPC peering is configured between sandboxes
# 3. No shared VPC is used
# Therefore, cross-VPC traffic is inherently blocked without explicit deny rules.
# The allow_internal rule above ensures only traffic from within the sandbox subnet is permitted.

# Firewall rule: Allow SSH from IAP (if external IP is disabled)
# This allows SSH via Identity-Aware Proxy
resource "google_compute_firewall" "allow_iap_ssh" {
  count = var.sandbox_config.enable_external_ip ? 0 : 1

  name    = "${var.sandbox_config.name}-allow-iap-ssh"
  network = google_compute_network.sandbox_vpc.name
  project = var.sandbox_config.project_id

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = [
    "35.235.240.0/20" # IAP TCP forwarding range
  ]
  target_tags = ["${var.sandbox_config.name}-ssh"]

  description = "Allow SSH via IAP for sandbox ${var.sandbox_config.name}"
}

# Firewall rule: Allow SSH from internet (if external IP is enabled)
resource "google_compute_firewall" "allow_ssh" {
  count = var.sandbox_config.enable_external_ip ? 1 : 0

  name    = "${var.sandbox_config.name}-allow-ssh"
  network = google_compute_network.sandbox_vpc.name
  project = var.sandbox_config.project_id

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["${var.sandbox_config.name}-ssh"]

  description = "Allow SSH from internet for sandbox ${var.sandbox_config.name}"
}
