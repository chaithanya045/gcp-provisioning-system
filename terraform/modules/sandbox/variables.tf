variable "sandbox_config" {
  description = "Configuration for a single sandbox"
  type = object({
    sandbox_id         = number
    name               = string
    project_id         = string
    region             = string
    zone               = string
    machine_type       = string
    vm_image           = string
    enable_external_ip = bool
  })
}
