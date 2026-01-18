output "sandbox_name" {
  description = "Name of the sandbox"
  value       = var.sandbox_config.name
}

output "vpc_name" {
  description = "VPC name for the sandbox"
  value       = google_compute_network.sandbox_vpc.name
}

output "subnet_name" {
  description = "Subnet name for the sandbox"
  value       = google_compute_subnetwork.sandbox_subnet.name
}

output "subnet_cidr" {
  description = "CIDR range for the sandbox subnet"
  value       = google_compute_subnetwork.sandbox_subnet.ip_cidr_range
}

output "vm_name" {
  description = "VM name for the sandbox"
  value       = google_compute_instance.sandbox_vm.name
}

output "vm_internal_ip" {
  description = "Internal IP address of the sandbox VM"
  value       = google_compute_instance.sandbox_vm.network_interface[0].network_ip
}

output "vm_external_ip" {
  description = "External IP address of the sandbox VM (if enabled)"
  value       = var.sandbox_config.enable_external_ip ? google_compute_instance.sandbox_vm.network_interface[0].access_config[0].nat_ip : null
}

output "service_account_email" {
  description = "Service account email for the sandbox"
  value       = google_service_account.sandbox_sa.email
}

output "bigquery_dataset_id" {
  description = "BigQuery dataset ID for the sandbox"
  value       = google_bigquery_dataset.sandbox_dataset.dataset_id
}

output "bigquery_dataset_location" {
  description = "BigQuery dataset location"
  value       = google_bigquery_dataset.sandbox_dataset.location
}
