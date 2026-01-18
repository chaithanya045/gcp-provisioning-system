variable "project_id" {
  description = "GCP Project ID where sandboxes will be provisioned"
  type        = string
}

variable "region" {
  description = "GCP Region for sandbox resources"
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "GCP Zone for compute resources"
  type        = string
  default     = "us-central1-a"
}

variable "sandbox_count" {
  description = "Number of sandbox environments to provision"
  type        = number
  default     = 1
}

variable "vm_machine_type" {
  description = "Machine type for sandbox VMs"
  type        = string
  default     = "e2-micro"
}

variable "vm_image" {
  description = "OS image for sandbox VMs"
  type        = string
  default     = "ubuntu-os-cloud/ubuntu-2204-lts"
}

variable "enable_external_ip" {
  description = "Enable external IP for VMs (for SSH access via IAP or direct)"
  type        = bool
  default     = false
}

variable "sandbox_name_prefix" {
  description = "Prefix for sandbox resource names"
  type        = string
  default     = "sandbox"
}
