output "sandboxes" {
  description = "Sandbox environment details"
  value = {
    for k, v in module.sandbox : k => {
      sandbox_name          = v.sandbox_name
      vpc_name              = v.vpc_name
      subnet_name           = v.subnet_name
      vm_name               = v.vm_name
      vm_internal_ip        = v.vm_internal_ip
      vm_external_ip        = v.vm_external_ip
      service_account_email = v.service_account_email
      bigquery_dataset_id   = v.bigquery_dataset_id
    }
  }
}

output "sandbox_count" {
  description = "Number of sandboxes provisioned"
  value       = var.sandbox_count
}
